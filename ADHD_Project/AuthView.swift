//
//  AuthView.swift
//  ADHD_Project
//
//  Created by AI Assistant.
//

import SwiftUI

struct AuthView: View {
    @EnvironmentObject var firebase: FirebaseManager
    
    @State private var email = ""
    @State private var password = ""
    @State private var username = ""
    @State private var isSignUp = false
    @State private var errorMessage = ""
    @State private var isLoading = false
    
    var body: some View {
        ZStack {
            // Premium Gradient Background
            LinearGradient(colors: [Color.brand.opacity(0.1), Color.pageBG], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Branding
                VStack(spacing: 12) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 80))
                        .foregroundColor(.brand)
                        .symbolRenderingMode(.hierarchical)
                    
                    Text(isSignUp ? "Join the Tribe" : "Welcome Back")
                        .font(.system(.largeTitle, design: .rounded, weight: .black))
                    
                    Text(isSignUp ? "Start your neuro-harmonious journey." : "Focus is waiting for you.")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)
                
                // Form Fields
                VStack(spacing: 16) {
                    if isSignUp {
                        customTextField(title: "Username", icon: "person.fill", text: $username)
                    }
                    
                    customTextField(title: "Email", icon: "envelope.fill", text: $email, keyboardType: .emailAddress)
                    
                    customSecureField(title: "Password", icon: "lock.fill", text: $password)
                }
                
                if !errorMessage.isEmpty {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                        Text(errorMessage)
                    }
                    .font(.system(.caption, design: .rounded, weight: .medium))
                    .foregroundColor(.red)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
                
                VStack(spacing: 16) {
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        Task { await authenticate() }
                    } label: {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text(isSignUp ? "Create Account" : "Sign In")
                                    .fontWeight(.bold)
                                Image(systemName: "arrow.right")
                            }
                        }
                        .font(.system(.body, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.brand)
                                .shadow(color: Color.brand.opacity(0.4), radius: 10, x: 0, y: 5)
                        )
                    }
                    .disabled(isLoading || email.isEmpty || password.isEmpty || (isSignUp && username.isEmpty))
                    
                    Button(action: {
                        withAnimation(.spring()) {
                            isSignUp.toggle()
                            errorMessage = ""
                        }
                    }) {
                        Text(isSignUp ? "Already have an account? **Log In**" : "Don't have an account? **Sign Up**")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundColor(.primary)
                    }
                }
                
                Spacer()
            }
            .padding(30)
        }
    }
    
    @ViewBuilder
    private func customTextField(title: String, icon: String, text: Binding<String>, keyboardType: UIKeyboardType = .default) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.brand)
                .frame(width: 20)
            TextField(title, text: text)
                .autocapitalization(.none)
                .keyboardType(keyboardType)
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.04), radius: 5, x: 0, y: 2)
    }
    
    @ViewBuilder
    private func customSecureField(title: String, icon: String, text: Binding<String>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.brand)
                .frame(width: 20)
            SecureField(title, text: text)
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.04), radius: 5, x: 0, y: 2)
    }
    
    private func authenticate() async {
        isLoading = true
        errorMessage = ""
        do {
            if isSignUp {
                try await firebase.signUp(email: email, pass: password, username: username)
            } else {
                try await firebase.login(email: email, pass: password)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
