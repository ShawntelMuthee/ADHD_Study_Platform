//
//  UserSearchView.swift
//  ADHD_Project
//
//  Created by AI Assistant.
//

import SwiftUI

struct UserSearchView: View {
    @EnvironmentObject var firebase: FirebaseManager
    @Environment(\.dismiss) var dismiss
    
    @State private var searchText = ""
    @State private var searchResults: [FirebaseManager.UserProfile] = []
    @State private var isLoading = false
    
    var body: some View {
        NavigationStack {
            VStack {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search usernames...", text: $searchText)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .onSubmit {
                            Task { await performSearch() }
                        }
                    
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                            searchResults = []
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .padding(.horizontal)
                
                if isLoading {
                    ProgressView()
                        .padding()
                }
                
                List(searchResults) { user in
                    HStack {
                        Circle()
                            .fill(user.activeStatus ? Color(hex: "#34C759") : Color.gray)
                            .frame(width: 12, height: 12)
                        
                        Text(user.username)
                            .font(.headline)
                        
                        Spacer()
                        
                        Button {
                            sendInvite(to: user)
                        } label: {
                            Text("Invite")
                                .font(.caption.bold())
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color(hex: "#007AFF"))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.plain)
            }
            .background(Color.pageBG)
            .navigationTitle("Find Study Partners")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
    
    private func performSearch() async {
        guard !searchText.isEmpty else { return }
        isLoading = true
        do {
            searchResults = try await firebase.searchUsers(by: searchText)
        } catch {
            print("Search error: \\(error)")
        }
        isLoading = false
    }
    
    private func sendInvite(to user: FirebaseManager.UserProfile) {
        // In a real app, write an invitation document to Firestore 
        // triggering a push notification or showing in an Inbox view.
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
