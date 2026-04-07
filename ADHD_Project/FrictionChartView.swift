//
//  FrictionChartView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI
import Charts

struct FrictionMetric: Identifiable {
    let id = UUID()
    let timeOfDay: String
    let count: Int
}

struct FrictionChartView: View {
    var frictionPoints: [FrictionPoint]
    
    // Process the raw friction points into buckets
    private var chartData: [FrictionMetric] {
        var buckets: [String: Int] = [
            "Morning (5AM-12PM)": 0,
            "Afternoon (12PM-5PM)": 0,
            "Evening (5PM-10PM)": 0,
            "Night (10PM-5AM)": 0
        ]
        
        let calendar = Calendar.current
        for point in frictionPoints {
            let hour = calendar.component(.hour, from: point.timestamp)
            
            if hour >= 5 && hour < 12 {
                buckets["Morning (5AM-12PM)", default: 0] += 1
            } else if hour >= 12 && hour < 17 {
                buckets["Afternoon (12PM-5PM)", default: 0] += 1
            } else if hour >= 17 && hour < 22 {
                buckets["Evening (5PM-10PM)", default: 0] += 1
            } else {
                buckets["Night (10PM-5AM)", default: 0] += 1
            }
        }
        
        // Return array in chronological order
        return [
            FrictionMetric(timeOfDay: "Morning", count: buckets["Morning (5AM-12PM)"] ?? 0),
            FrictionMetric(timeOfDay: "Afternoon", count: buckets["Afternoon (12PM-5PM)"] ?? 0),
            FrictionMetric(timeOfDay: "Evening", count: buckets["Evening (5PM-10PM)"] ?? 0),
            FrictionMetric(timeOfDay: "Night", count: buckets["Night (10PM-5AM)"] ?? 0)
        ]
    }
    
    // Find the highest bucket to give actionable advice
    private var peakFrictionTime: String? {
        chartData.max(by: { $0.count < $1.count })?.timeOfDay
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Your Friction Profile")
                    .font(.system(.headline, design: .rounded, weight: .bold))
                
                if let peak = peakFrictionTime, frictionPoints.count > 0 {
                    Text("You tend to struggle most with tasks in the **\(peak)**. Plan your hardest work for other times.")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            
            if frictionPoints.isEmpty {
                Text("Log friction during a timer to see your energy profile here.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                Chart(chartData) { item in
                    BarMark(
                        x: .value("Time of Day", item.timeOfDay),
                        y: .value("Friction Count", item.count)
                    )
                    .foregroundStyle(Color(hex: "#FF3B30").gradient)
                    .cornerRadius(6)
                }
                .frame(height: 180)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
            }
        }
        .padding()
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
