//
//  FirebaseManager.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import Foundation
import FirebaseCore
import FirebaseAuth
import Combine
import FirebaseFirestore

@MainActor
final class FirebaseManager: ObservableObject {
    
    // Singleton
    static let shared = FirebaseManager()
    
    let db: Firestore
    let auth: Auth
    
    @Published var currentUser: User? = nil
    
    private init() {
        self.db = Firestore.firestore()
        self.auth = Auth.auth()
        
        // 4. Offline Support: Enable Firestore's Offline Persistence
        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings()
        db.settings = settings
    }
    
    // MARK: - 1. Authentication
    
    struct UserProfile: Codable, Identifiable {
        var id: String?
        var uid: String
        var username: String
        var activeStatus: Bool
    }
    
    func checkAuthState() {
        self.currentUser = auth.currentUser
    }
    
    func login(email: String, pass: String) async throws {
        let result = try await auth.signIn(withEmail: email, password: pass)
        self.currentUser = result.user
        try await updateActiveStatus(true)
    }
    
    func signUp(email: String, pass: String, username: String) async throws {
        let result = try await auth.createUser(withEmail: email, password: pass)
        self.currentUser = result.user
        
        let profile = UserProfile(uid: result.user.uid, username: username, activeStatus: true)
        let data = try Firestore.Encoder().encode(profile)
        try await db.collection("users").document(result.user.uid).setData(data)
    }
    
    func logout() {
        Task { try? await updateActiveStatus(false) }
        try? auth.signOut()
        self.currentUser = nil
    }
    
    func updateActiveStatus(_ isActive: Bool) async throws {
        guard let uid = currentUser?.uid else { return }
        try await db.collection("users").document(uid).setData(["activeStatus": isActive], merge: true)
    }
    
    func searchUsers(by phrase: String) async throws -> [UserProfile] {
        let query = try await db.collection("users")
            .whereField("username", isGreaterThanOrEqualTo: phrase)
            .whereField("username", isLessThanOrEqualTo: phrase + "\u{f8ff}")
            .getDocuments()
        
        return query.documents.compactMap { try? $0.data(as: UserProfile.self) }
    }
    
    var userId: String {
        currentUser?.uid ?? "unknown_user"
    }
    
    // MARK: - 3. Data Sync Operations
    
    func saveTask(_ task: TaskItem) async throws {
        let docRef = db.collection("users").document(userId).collection("tasks").document(task.id.uuidString)
        let data = try Firestore.Encoder().encode(task)
        try await docRef.setData(data)
    }
    
    func deleteTask(id: String) async throws {
        let docRef = db.collection("users").document(userId).collection("tasks").document(id)
        try await docRef.delete()
    }
    
    func logFriction(event: FrictionPoint) async throws {
        let docRef = db.collection("users").document(userId).collection("frictionEvents").document(event.id.uuidString)
        let data = try Firestore.Encoder().encode(event)
        try await docRef.setData(data)
    }
    
    func deleteFriction(id: String) async throws {
        let docRef = db.collection("users").document(userId).collection("frictionEvents").document(id)
        try await docRef.delete()
    }
    
    func saveBrainDump(note: String) async throws {
        let id = UUID().uuidString
        let docRef = db.collection("users").document(userId).collection("BrainDumps").document(id)
        try await docRef.setData([
            "id": id,
            "note": note,
            "timestamp": FieldValue.serverTimestamp()
        ])
    }
    
    // MARK: - Lite Mode Data Retrieval
    
    func fetchUserHistory() async throws -> (tasks: [TaskItem], friction: [FrictionPoint]) {
        // Fetch last 30 days of effort data for the Progress Archive with a limit
        let tasksQuery = db.collection("users").document(userId).collection("tasks")
            .whereField("isComplete", isEqualTo: true)
            .order(by: "createdAt", descending: true)
            .limit(to: 20) // 3. Lite Mode: Limit queries
            
        let fetchTasks = try await tasksQuery.getDocuments()
        let fetchedTasks = fetchTasks.documents.compactMap { try? $0.data(as: TaskItem.self) }
        
        let frictionQuery = db.collection("users").document(userId).collection("frictionEvents")
            .order(by: "timestamp", descending: true)
            .limit(to: 20)
            
        let fetchFriction = try await frictionQuery.getDocuments()
        let fetchedFriction = fetchFriction.documents.compactMap { try? $0.data(as: FrictionPoint.self) }
        
        return (fetchedTasks, fetchedFriction)
    }
    struct BrainDumpData: Codable, Identifiable {
        var id: String
        var note: String
        var timestamp: Date?
    }
    
    func fetchBrainDumps() async throws -> [BrainDumpData] {
        let fetch = try await db.collection("users").document(userId).collection("BrainDumps")
            .order(by: "timestamp", descending: true)
            .limit(to: 20)
            .getDocuments()
            
        return fetch.documents.compactMap { try? $0.data(as: BrainDumpData.self) }
    }
}
