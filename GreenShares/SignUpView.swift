import SwiftUI
import SwiftData

struct SignUpView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var authManager = AuthenticationManager()
    
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isVerifying = false
    @State private var isVerified = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    @Binding var isLoggedIn: Bool
    let onUserLogin: (String) -> Void
    
    var body: some View {
        NavigationStack {
            ZStack {
                VStack(spacing: 25) {
                    Text("Create Account")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .padding(.top, 50)
                    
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
                    .padding(.horizontal)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.headline)
                        SecureField("Minimum 8 characters", text: $password)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                .fill(Color(.systemGray6))
                            )
                    }
                    .padding(.horizontal)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Confirm Password")
                            .font(.headline)
                        SecureField("Re-enter password", text: $confirmPassword)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                .fill(Color(.systemGray6))
                            )
                    }
                    .padding(.horizontal)
                    
                    Button(action: createAccount) {
                        if authManager.isLoading {
                            HStack {
                                ProgressView()
                                Text("Creating Account...")
                            }
                        } else {
                            Text("Create Account")
                        }
                    }
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(email.isEmpty || password.isEmpty || password != confirmPassword ? Color.gray : Color.green)
                    )
                    .disabled(email.isEmpty || password.isEmpty || password != confirmPassword)
                    .padding(.horizontal)
                    
                    Spacer()
                    
                    Button("Already have an account? Sign in") {
                        dismiss()
                    }
                    .font(.subheadline)
                    .foregroundColor(.blue)
                    .padding(.bottom)
                }
                
                if isVerifying {
                    Color.black.opacity(0.5)
                        .edgesIgnoringSafeArea(.all)
                    
                    VStack(spacing: 20) {
                        if !isVerified {
                            ProgressView()
                                .scaleEffect(2.0)
                                .padding()
                            Text("Verifying account...")
                                .font(.headline)
                                .foregroundColor(.white)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                                .resizable()
                                .frame(width: 100, height: 100)
                                .foregroundColor(.green)
                            Text("Verified!")
                                .font(.title)
                                .bold()
                                .foregroundColor(.white)
                        }
                    }
                    .frame(width: 250, height: 250)
                    .background(
                        RoundedRectangle(cornerRadius: 25)
                            .fill(Color.black.opacity(0.7))
                    )
                }
            }
            .navigationBarBackButtonHidden(true)
            .navigationBarItems(leading: Button(action: {
                dismiss()
            }) {
                Image(systemName: "arrow.left")
                    .foregroundColor(.primary)
            })
            .onAppear {
                authManager.setModelContext(modelContext)
            }
            .alert(authManager.authenticationError ?? "Error", isPresented: $showAlert) {
                Button("OK") {
                    if isVerified {
                        onUserLogin(email)
                    }
                }
            } message: {
                Text(authManager.authenticationError ?? "")
            }
        }
    }
    
    private func createAccount() {
        isVerifying = true
        
        Task {
            do {
                let success = try await authManager.registerUser(email: email, password: password)
                await MainActor.run {
                    if success {
                        isVerified = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                            onUserLogin(email)
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    authManager.authenticationError = error.localizedDescription
                    showAlert = true
                    isVerifying = false
                }
            }
        }
    }
}
