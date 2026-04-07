//
//  HistoryView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI

struct HistoryView: View {

    @EnvironmentObject var store: TaskStore

    var body: some View {
        NavigationStack {
            Group {
                if store.historyTasks.isEmpty && store.historyFrictionPoints.isEmpty {
                    emptyState
                } else {
                    List {
                        // MARK: Friction Analytics Chart
                        if !store.historyFrictionPoints.isEmpty {
                            Section {
                                FrictionChartView(frictionPoints: store.historyFrictionPoints)
                                    .listRowInsets(EdgeInsets()) // Removes list padding around card
                                    .listRowBackground(Color.clear)
                            }
                        }
                        // Completed Tasks
                        if !store.historyTasks.isEmpty {
                            Section {
                                ForEach(store.historyTasks) { task in
                                    completedRow(task)
                                }
                                .onDelete { offsets in
                                    store.deleteTasks(at: offsets)
                                }
                            } header: {
                                Label("Completed Goals", systemImage: "checkmark.seal.fill")
                                    .foregroundColor(Color.brandGreen)
                                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                            }
                        }

                        // Friction Points
                        if !store.historyFrictionPoints.isEmpty {
                            Section {
                                ForEach(store.historyFrictionPoints) { fp in
                                    frictionRow(fp)
                                }
                                .onDelete(perform: store.deleteFrictionPoints)
                            } header: {
                                Label("Friction Points", systemImage: "exclamationmark.triangle.fill")
                                    .foregroundColor(Color(hex: "#FF3B30"))
                                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("History")
            .onAppear {
                // Fetch history only when viewing this tab (Lite Mode)
                store.fetchHistory()
            }
        }
    }

    // MARK: - Completed Row
    @ViewBuilder
    private func completedRow(_ task: TaskItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(Color.brandGreen)
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(.body, design: .rounded, weight: .medium))
                    .strikethrough(true, color: .secondary)
                    .foregroundColor(.secondary)
                HStack(spacing: 4) {
                    Text("\(task.sprints.count) sprints")
                    Text("•")
                    Text(task.createdAt, style: .date)
                }
                .font(.system(.caption, design: .rounded))
                .foregroundColor(Color.secondary.opacity(0.7))
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Friction Row
    @ViewBuilder
    private func frictionRow(_ fp: FrictionPoint) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "hand.raised.fill")
                .foregroundColor(Color(hex: "#FF3B30"))
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(fp.taskTitle)
                    .font(.system(.body, design: .rounded, weight: .medium))
                if !fp.note.isEmpty {
                    Text(fp.note)
                        .font(.system(.caption, design: .rounded))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                HStack(spacing: 4) {
                    Text("Pomodoro #\(fp.pomodoroSession)")
                    Text("•")
                    Text(fp.timestamp, style: .time)
                    Text("•")
                    Text(fp.timestamp, style: .date)
                }
                .font(.system(.caption2, design: .rounded))
                .foregroundColor(Color.secondary.opacity(0.7))
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.badge.questionmark")
                .font(.system(size: 54))
                .foregroundColor(.secondary.opacity(0.4))
            Text("Nothing here yet")
                .font(.system(.title3, design: .rounded, weight: .bold))
            Text("Complete a goal or start a focus session\nand your history will appear here.")
                .font(.system(.body, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

#Preview {
    HistoryView()
        .environmentObject(TaskStore())
}
