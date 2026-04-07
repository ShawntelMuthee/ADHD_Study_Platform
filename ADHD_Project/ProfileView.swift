//
//  ProfileView.swift
//  ADHD_Project
//
//  Created by AI Assistant.
//

import SwiftUI
import FirebaseAuth

struct ProfileView: View {
    @EnvironmentObject var firebase: FirebaseManager
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Color.brand.opacity(0.1))
                                .frame(width: 60, height: 60)
                            Text(String(firebase.currentUser?.email?.prefix(1) ?? "U").uppercased())
                                .font(.title.bold())
                                .foregroundColor(.brand)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(firebase.currentUser?.email ?? "User")
                                .font(.headline)
                            Text("ADHD Architect")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                Section("Account Settings") {
                    Button(role: .destructive) {
                        firebase.logout()
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                            Text("Log Out")
                        }
                    }
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
