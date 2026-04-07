//
//  TaskStore.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import Foundation
import Combine
import FirebaseFirestore
import FirebaseAuth
import SwiftUI

// MARK: - TaskStore

@MainActor
final class TaskStore: ObservableObject {

    // MARK: Published State
    @Published var tasks: [TaskItem] = []
    
    // For the History tab
    @Published var historyTasks: [TaskItem] = []
    @Published var historyFrictionPoints: [FrictionPoint] = []
    
    @Published var lastCompletedTaskID: UUID?   // used to trigger .sensoryFeedback

    private var db: Firestore { FirebaseManager.shared.db }
    private var userId: String { FirebaseManager.shared.userId }
    
    private var tasksListener: ListenerRegistration?

    init() {}
    
    deinit {
        tasksListener?.remove()
    }
    
    // MARK: - Real-time Listeners
    func setupListeners() {
        // 1. Clean up any existing listener to prevent duplicates
        tasksListener?.remove()
        
        // 2. Refresh userId from the manager
        let currentUserId = FirebaseManager.shared.userId
        
        // 3. Ensure we have a valid, logged-in user before listening
        guard !currentUserId.isEmpty && currentUserId != "unknown_user" else {
            print("DEBUG: TaskStore - No active userId yet, skipping listener setup.")
            return 
        }
        
        print("DEBUG: TaskStore - Setting up listeners for user: \(currentUserId)")
        
        // Listen to recent tasks (last 30) to keep memory usage low (Lite Mode approach)
        tasksListener = db.collection("users").document(currentUserId).collection("tasks")
            .order(by: "createdAt", descending: true)
            .limit(to: 30) // Only load recent tasks for Dashboard
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("ERROR: Firestore Listener failed: \(error.localizedDescription)")
                    return
                }
                
                guard let self = self, let docs = snapshot?.documents else { return }
                
                // Firestore offline persistence handles caching automatically,
                // so these updates pop instantly even with no wifi.
                self.tasks = docs.compactMap { try? $0.data(as: TaskItem.self) }
            }
    }

    // MARK: - Task CRUD

    func addTask(_ task: TaskItem) {
        // Optimistic UI update (optional, but snapshot listener usually fires instantly from cache)
        if !tasks.contains(where: { $0.id == task.id }) {
            tasks.insert(task, at: 0)
        }
        
        Task {
            try? await FirebaseManager.shared.saveTask(task)
        }
    }

    func toggleComplete(_ task: TaskItem) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[idx].isComplete.toggle()
        
        let updatedTask = tasks[idx]
        
        if updatedTask.isComplete {
            lastCompletedTaskID = task.id
        }
        
        Task {
            try? await FirebaseManager.shared.saveTask(updatedTask)
        }
    }

    func toggleSprint(taskID: UUID, sprintIndex: Int) {
        guard let idx = tasks.firstIndex(where: { $0.id == taskID }) else { return }
        tasks[idx].completedSprints[sprintIndex].toggle()
        
        // Auto-complete task when all sprints are done
        if !tasks[idx].sprints.isEmpty &&
           tasks[idx].completedSprints.allSatisfy({ $0 }) {
            tasks[idx].isComplete = true
            lastCompletedTaskID = taskID
        }
        
        let updatedTask = tasks[idx]
        
        Task {
            try? await FirebaseManager.shared.saveTask(updatedTask)
        }
    }

    func deleteTasks(at offsets: IndexSet) {
        // Find tasks to delete
        let tasksToDelete = offsets.map { historyTasks[$0] }
        historyTasks.remove(atOffsets: offsets) // Optimistic remove
        
        // Delete in tasks array internally too if they exist
        tasks.removeAll { t in tasksToDelete.contains(where: { $0.id == t.id }) }
        
        Task {
            for t in tasksToDelete {
                try? await FirebaseManager.shared.deleteTask(id: t.id.uuidString)
            }
        }
    }

    // Separate computed views for TodayView
    var completedTasks: [TaskItem] { tasks.filter { $0.isComplete } }
    var pendingTasks:   [TaskItem] { tasks.filter { !$0.isComplete } }

    // MARK: - Friction Points

    func addFrictionPoint(_ fp: FrictionPoint) {
        Task {
            try? await FirebaseManager.shared.logFriction(event: fp)
        }
    }

    func deleteFrictionPoints(at offsets: IndexSet) {
        let fpsToDelete = offsets.map { historyFrictionPoints[$0] }
        historyFrictionPoints.remove(atOffsets: offsets)
        
        Task {
            for fp in fpsToDelete {
                try? await FirebaseManager.shared.deleteFriction(id: fp.id.uuidString)
            }
        }
    }

    // MARK: - History (Lite Mode On-Demand Fetching)
    
    func fetchHistory() {
        Task {
            let history = try? await FirebaseManager.shared.fetchUserHistory()
            if let h = history {
                self.historyTasks = h.tasks
                self.historyFrictionPoints = h.friction
            }
        }
    }

    // MARK: - Awards Helpers
    // In a production environment, you'd use Firestore Aggregation queries (COUNT)
    // for this so you don't load everything. For this demo, we'll proxy it with fetched lengths.
    var totalCompleted: Int { historyTasks.count }
    var totalFriction:  Int { historyFrictionPoints.count }
}
