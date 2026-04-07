//
//  LiveActivityManager.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import Foundation
import ActivityKit

// Conditionally compile to prevent crashing if not available
final class LiveActivityManager {
    static let shared = LiveActivityManager()
    
    // Store the active session
    private var currentActivity: Activity<TimerAttributes>?
    
    func startActivity(title: String, durationInSeconds: Int, phase: String, colorHex: String) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        
        // Target end time
        let endTime = Date().addingTimeInterval(TimeInterval(durationInSeconds))
        
        let initialContentState = TimerAttributes.ContentState(
            endTime: endTime,
            phaseName: phase,
            colorHex: colorHex
        )
        
        let activityAttributes = TimerAttributes(taskTitle: title)
        
        // Check for an existing activity and end it before starting a new one
        endActivity()
        
        do {
            currentActivity = try Activity.request(
                attributes: activityAttributes,
                content: .init(state: initialContentState, staleDate: nil),
                pushType: nil
            )
        } catch {
            print("Failed to request Line Activity: \(error.localizedDescription)")
        }
    }
    
    func updateActivity(phase: String, durationInSeconds: Int, colorHex: String) {
        guard let activity = currentActivity else { return }
        
        let endTime = Date().addingTimeInterval(TimeInterval(durationInSeconds))
        
        let updatedState = TimerAttributes.ContentState(
            endTime: endTime,
            phaseName: phase,
            colorHex: colorHex
        )
        
        Task {
            await activity.update(
                ActivityContent<TimerAttributes.ContentState>(
                    state: updatedState,
                    staleDate: nil
                )
            )
        }
    }
    
    func endActivity() {
        guard let activity = currentActivity else { return }
        Task {
            // Dismiss immediately
            await activity.end(nil, dismissalPolicy: .immediate)
            self.currentActivity = nil
        }
    }
}
