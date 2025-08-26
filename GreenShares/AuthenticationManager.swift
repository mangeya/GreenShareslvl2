//
//  AuthenticationManager.swift
//  GreenShares
//
//  Created by m kaushik on 8/26/25.
//

import SwiftUI
import SwiftData
import CryptoKit
import Security
import LocalAuthentication

@Observable
class AuthenticationManager {
    private var modelContext: ModelContext?
    
    var isLoggedIn = false
    var currentUserEmail: String?
    var authenticationError: String?
    var isLoading = false
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    func registerUser(email: String, password: String) async throws -> Bool {
        guard let context = modelContext else {
            throw AuthError.noContext
        }
        
        isLoading = true
        authenticationError = nil
        
        guard isValidEmail(email) else {
            throw AuthError.invalidEmail
        }
        
        guard isStrongPassword(password) else {
            throw AuthError.weakPassword
        }
        
        let descriptor = FetchDescriptor<User>(
            predicate: #Predicate<User> { user in
                user.email == email
            }
        )
        
        let existingUsers = try context.fetch(descriptor)
        if !existingUsers.isEmpty {
            throw AuthError.userExists
        }
        
        let hashedPassword = hashPassword(password)
        
        let newUser = User(email: email)
        context.insert(newUser)
        
        try storeCredentials(email: email, password: hashedPassword)
        
        try context.save()
        
        isLoading = false
        return true
    }
    
    func loginUser(email: String, password: String) async throws -> Bool {
        guard let context = modelContext else {
            throw AuthError.noContext
        }
        
        isLoading = true
        authenticationError = nil
        
        guard !email.isEmpty, !password.isEmpty else {
            throw AuthError.emptyCredentials
        }
        
        let descriptor = FetchDescriptor<User>(
            predicate: #Predicate<User> { user in
                user.email == email
            }
        )
        
        let users = try context.fetch(descriptor)
        guard let user = users.first else {
            throw AuthError.userNotFound
        }
        
        guard try verifyPassword(email: email, password: password) else {
            throw AuthError.invalidCredentials
        }
        
        isLoggedIn = true
        currentUserEmail = email
        isLoading = false
        return true
    }
    
    func authenticateWithBiometrics() async throws -> Bool {
        let context = LAContext()
        var error: NSError?
        
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            throw AuthError.biometricNotAvailable
        }
        
        let success = try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Authenticate to access GreenShares")
        if success, let email = UserDefaults.standard.string(forKey: "logged_in_user_email") {
            isLoggedIn = true
            currentUserEmail = email
            return true
        } else {
            throw AuthError.biometricFailed
        }
    }
    
    func requestPasswordReset(email: String) async throws -> Bool {
        guard let context = modelContext else {
            throw AuthError.noContext
        }
        
        let descriptor = FetchDescriptor<User>(
            predicate: #Predicate<User> { user in
                user.email == email
            }
        )
        
        guard try context.fetch(descriptor).first != nil else {
            throw AuthError.userNotFound
        }
        
        let resetToken = UUID().uuidString
        try storeResetToken(email: email, token: resetToken)
        
        // Simulate sending email (in production, use an email service)
        print("Reset token for \(email): \(resetToken)")
        
        return true
    }
    
    func resetPassword(email: String, token: String, newPassword: String) async throws -> Bool {
        guard let context = modelContext else {
            throw AuthError.noContext
        }
        
        guard isStrongPassword(newPassword) else {
            throw AuthError.weakPassword
        }
        
        guard try verifyResetToken(email: email, token: token) else {
            throw AuthError.invalidResetToken
        }
        
        let hashedPassword = hashPassword(newPassword)
        try storeCredentials(email: email, password: hashedPassword)
        try clearResetToken(email: email)
        
        return true
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        let predicate = NSPredicate(format: "SELF MATCHES %@", emailRegEx)
        return predicate.evaluate(with: email)
    }
    
    private func isStrongPassword(_ password: String) -> Bool {
        let passwordRegEx = "^(?=.*[A-Z])(?=.*[0-9])(?=.*[a-z]).{8,}$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", passwordRegEx)
        return predicate.evaluate(with: password)
    }
    
    private func hashPassword(_ password: String) -> String {
        let inputData = Data(password.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }
    
    private func verifyPassword(email: String, password: String) throws -> Bool {
        let service = "GreenShares"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: email,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        
        guard status == errSecSuccess, let data = item as? Data, let storedPassword = String(data: data, encoding: .utf8) else {
            throw AuthError.noStoredCredentials
        }
        
        return storedPassword == hashPassword(password)
    }
    
    private func storeCredentials(email: String, password: String) throws {
        let service = "GreenShares"
        let passwordData = password.data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: email,
            kSecValueData as String: passwordData
        ]
        
        SecItemDelete(query as CFDictionary)
        
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw AuthError.keychainError
        }
    }
    
    private func storeResetToken(email: String, token: String) throws {
        let service = "GreenShares"
        let account = "\(email)_reset"
        let tokenData = token.data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: tokenData
        ]
        
        SecItemDelete(query as CFDictionary)
        
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw AuthError.keychainError
        }
    }
    
    private func verifyResetToken(email: String, token: String) throws -> Bool {
        let service = "GreenShares"
        let account = "\(email)_reset"
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess,
              let tokenData = result as? Data,
              let storedToken = String(data: tokenData, encoding: .utf8) else {
            return false
        }
        
        return storedToken == token
    }
    
    private func clearResetToken(email: String) throws {
        let account = "\(email)_reset"
        let service = "GreenShares"
        
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        
        SecItemDelete(deleteQuery as CFDictionary)
    }
}

enum AuthError: LocalizedError {
    case noContext
    case invalidEmail
    case weakPassword
    case userExists
    case userNotFound
    case invalidCredentials
    case emptyCredentials
    case keychainError
    case biometricNotAvailable
    case biometricFailed
    case noStoredCredentials
    case invalidResetToken
    
    var errorDescription: String? {
        switch self {
        case .noContext:
            return "Database context not available"
        case .invalidEmail:
            return "Please enter a valid email address"
        case .weakPassword:
            return "Password must be at least 8 characters with uppercase, lowercase, and number"
        case .userExists:
            return "An account with this email already exists"
        case .userNotFound:
            return "No account found with this email"
        case .invalidCredentials:
            return "Invalid email or password"
        case .emptyCredentials:
            return "Please enter both email and password"
        case .keychainError:
            return "Secure storage error occurred"
        case .biometricNotAvailable:
            return "Biometric authentication not available on this device"
        case .biometricFailed:
            return "Biometric authentication failed"
        case .noStoredCredentials:
            return "No stored credentials found"
        case .invalidResetToken:
            return "Invalid or expired reset token"
        }
    }
}
