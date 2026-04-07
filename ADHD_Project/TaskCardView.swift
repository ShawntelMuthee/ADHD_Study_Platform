//
//  TaskCardView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI

struct TaskCardView: View {

    @EnvironmentObject var store: TaskStore
    var task: TaskItem
    var liteMode: Bool

    @State private var showingTimer: Bool = false

    // Sprint completion progress 0.0 – 1.0
    private var sprintProgress: Double {
        guard !task.sprints.isEmpty else { return task.isComplete ? 1.0 : 0.0 }
        let done = task.completedSprints.filter { $0 }.count
        return Double(done) / Double(task.sprints.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            // MARK: Header row
            HStack(alignment: .top, spacing: 12) {

                // Completion checkbox
                Button {
                    store.toggleComplete(task)
                } label: {
                    Image(systemName: task.isComplete ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 26))
                        .foregroundColor(task.isComplete ? Color.brand : Color.secondary.opacity(0.5))
                        .animation(.spring(response: 0.3), value: task.isComplete)
                }
                .buttonStyle(.plain)

                // Title
                VStack(alignment: .leading, spacing: 3) {
                    Text(task.title)
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .strikethrough(task.isComplete, color: .secondary)
                        .foregroundColor(task.isComplete ? .secondary : .primary)
                        .lineLimit(2)

                    if !task.sprints.isEmpty {
                        Text("\(task.completedSprints.filter { $0 }.count)/\(task.sprints.count) sprints")
                            .font(.system(.caption, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Focus button
                if !task.isComplete {
                    Button {
                        showingTimer = true
                    } label: {
                        Label("Focus", systemImage: "timer")
                            .font(.system(.caption, design: .rounded, weight: .semibold))
                            .foregroundColor(Color.brand)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.brand.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            // MARK: Sprint progress bar
            if !task.sprints.isEmpty {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.15))
                            .frame(height: 6)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(task.isComplete ? Color.brandGreen : Color.brand)
                            .frame(width: geo.size.width * sprintProgress, height: 6)
                            .animation(.spring(response: 0.4), value: sprintProgress)
                    }
                }
                .frame(height: 6)

                // Sprint chips (visible when progress > 0 or always for non-lite)
                if !liteMode {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 6)], spacing: 6) {
                        ForEach(Array(task.sprints.enumerated()), id: \.offset) { idx, sprint in
                            sprintChip(sprint: sprint, done: task.completedSprints[idx], taskID: task.id, idx: idx)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: liteMode ? .clear : Color.black.opacity(0.07),
                radius: 8, x: 0, y: 3)
        .fullScreenCover(isPresented: $showingTimer) {
            TimerView(task: task)
        }
    }

    // MARK: - Sprint Chip
    @ViewBuilder
    private func sprintChip(sprint: String, done: Bool, taskID: UUID, idx: Int) -> some View {
        Button {
            store.toggleSprint(taskID: taskID, sprintIndex: idx)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.caption2)
                    .foregroundColor(done ? Color.brandGreen : .secondary)
                Text(sprint)
                    .font(.system(.caption2, design: .rounded))
                    .lineLimit(1)
                    .foregroundColor(done ? .secondary : .primary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(done ? Color.brandGreen.opacity(0.12) : Color.primary.opacity(0.06))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    let store = TaskStore()
    let task = TaskItem(title: "Study for Maths exam",
                        sprints: ["Review Chapter 3", "Practice questions", "Flashcards"])
    return TaskCardView(task: task, liteMode: false)
        .environmentObject(store)
        .padding()
        .background(Color.pageBG)
}
