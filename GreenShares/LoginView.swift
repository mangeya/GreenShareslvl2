
import SwiftUI
import SwiftData

struct LoginView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var authManager = AuthenticationManager()
    
    @Binding var isLoggedIn: Bool
    let onUserLogin: (String) -> Void
    
    @State private var email = ""
    @State private var password = ""
    @State private var showForgotPassword = false
    @State private var showBiometricLogin = false
    @State private var showAlert = false
    @State private var alertMessage = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 25) {
                VStack(spacing: 10) {
                    Text("Welcome Back")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Sign in to your GreenShares account")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 50)
                
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email")
                            .font(.headline)
                        TextField("name@example.com", text: $email)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)
                            .keyboardType(.emailAddress)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color(.systemGray6))
                            )
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.headline)
                        SecureField("Enter your password", text: $password)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color(.systemGray6))
                            )
                    }
                    
                    HStack {
                        Spacer()
                        Button("Forgot Password?") {
                            showForgotPassword = true
                        }
                        .font(.subheadline)
                        .foregroundColor(.blue)
                    }
                }
                .padding(.horizontal)
                
                Button(action: loginUser) {
                    if authManager.isLoading {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Signing In...")
                        }
                    } else {
                        Text("Sign In")
                    }
                }
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(email.isEmpty || password.isEmpty ? Color.gray : Color.green)
                )
                .disabled(email.isEmpty || password.isEmpty)
                .padding(.horizontal)
                
                Button(action: {
                    showBiometricLogin = true
                }) {
                    HStack {
                        Image(systemName: "faceid")
                        Text("Sign in with Face ID")
                    }
                    .font(.subheadline)
                    .foregroundColor(.blue)
                }
                .padding(.top, 10)
                
                Spacer()
            }
            .navigationTitle("Sign In")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showForgotPassword) {
                ForgotPasswordView()
            }
            .onAppear {
                authManager.setModelContext(modelContext)
                checkBiometricAvailability()
            }
            .alert(authManager.authenticationError ?? "Error", isPresented: $showAlert) {
                Button("OK") { }
            } message: {
                Text(authManager.authenticationError ?? "")
            }
        }
    }
    
    private func loginUser() {
        Task {
            do {
                let success = try await authManager.loginUser(email: email, password: password)
                if success {
                    onUserLogin(email)
                }
            } catch {
                authManager.authenticationError = error.localizedDescription
                showAlert = true
            }
        }
    }
    
    private func checkBiometricAvailability() {
        Task {
            do {
                _ = try await authManager.authenticateWithBiometrics()
                showBiometricLogin = true
            } catch {
                showBiometricLogin = false
            }
        }
    }
}

struct ForgotPasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var authManager = AuthenticationManager()
    
    @State private var email = ""
    @State private var resetToken = ""
    @State private var newPassword = ""
    @State private var showTokenField = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 25) {
                Text("Reset Password")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .padding(.top, 50)
                
                Text("Enter your email to receive a reset code")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                VStack(spacing: 15) {
                    TextField("Email", text: $email)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                        .keyboardType(.emailAddress)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color(.systemGray6))
                        )
                    
                    if showTokenField {
                        TextField("Enter reset code", text: $resetToken)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                .fill(Color(.systemGray6))
                            )
                        
                        SecureField("New password", text: $newPassword)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                .fill(Color(.systemGray6))
                            )
                    }
                }
                .padding(.horizontal)
                
                Button(showTokenField ? "Reset Password" : "Send Reset Code") {
                    if showTokenField {
                        resetPassword()
                    } else {
                        sendResetCode()
                    }
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                authManager.setModelContext(modelContext)
            }
            .alert("Password Reset", isPresented: $showAlert) {
                Button("OK") {
                    if alertMessage.contains("successfully") {
                        dismiss()
                    }
                }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    private func sendResetCode() {
        Task {
            do {
                _ = try await authManager.requestPasswordReset(email: email)
                await MainActor.run {
                    showTokenField = true
                    alertMessage = "Reset code sent to your email. Check your inbox and enter the code."
                    showAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = error.localizedDescription
                    showAlert = true
                }
            }
        }
    }
    
    private func resetPassword() {
        Task {
            do {
                _ = try await authManager.resetPassword(email: email, token: resetToken, newPassword: newPassword)
                await MainActor.run {
                    alertMessage = "Password reset successfully! You can now sign in with your new password."
                    showAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = error.localizedDescription
                    showAlert = true
                }
            }
        }
    }
}
