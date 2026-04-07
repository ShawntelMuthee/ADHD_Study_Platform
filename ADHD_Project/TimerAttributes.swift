//
//  TimerAttributes.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import ActivityKit
import Foundation

struct TimerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties (the countdown data)
        var endTime: Date
        var phaseName: String
        var colorHex: String
    }

    // Fixed non-changing properties
    var taskTitle: String
}
