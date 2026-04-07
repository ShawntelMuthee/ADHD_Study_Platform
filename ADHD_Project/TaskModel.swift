//
//  TaskModel.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import Foundation

// MARK: - TaskItem

struct TaskItem: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var isComplete: Bool = false
    var sprints: [String]
    var completedSprints: [Bool]
    var createdAt: Date = Date()

    init(title: String, sprints: [String]) {
        self.title = title
        self.sprints = sprints
        self.completedSprints = Array(repeating: false, count: sprints.count)
    }
}

// MARK: - FrictionPoint

struct FrictionPoint: Identifiable, Codable {
    var id: UUID = UUID()
    var taskTitle: String
    var timestamp: Date = Date()
    var note: String
    var pomodoroSession: Int  // which pomodoro session it occurred in
}

// MARK: - Pomodoro Phase

enum PomodoroPhase: String, Codable {
    case work = "Focus"
    case shortBreak = "Short Break"
    case longBreak = "Long Break"

    var duration: Int {
        switch self {
        case .work:       return 25 * 60  // 25 minutes
        case .shortBreak: return 5 * 60   //  5 minutes
        case .longBreak:  return 15 * 60  // 15 minutes
        }
    }

    var icon: String {
        switch self {
        case .work:       return "brain.head.profile"
        case .shortBreak: return "cup.and.saucer.fill"
        case .longBreak:  return "figure.walk"
        }
    }

    var tintColor: String {
        switch self {
        case .work:       return "#FF9500"
        case .shortBreak: return "#34C759"
        case .longBreak:  return "#007AFF"
        }
    }
}
