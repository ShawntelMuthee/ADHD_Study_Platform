//
//  AddGoalView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI

struct AddGoalView: View {

    @EnvironmentObject var store: TaskStore
    @Environment(\.dismiss) private var dismiss

    // MARK: State
    @State private var bigGoal: String = ""
    @State private var sprints: [String] = []
    @State private var showingSprints: Bool = false
    @State private var newSprintText: String = ""
    @FocusState private var goalFieldFocused: Bool
    @FocusState private var newSprintFieldFocused: Bool

    // MARK: Suggestions for scaffolding (mimic AI breakdown)
    private func atomize(_ goal: String) -> [String] {
        let g = goal.trimmingCharacters(in: .whitespaces).lowercased()
        if g.contains("exam") || g.contains("study") || g.contains("test") {
            return ["Review notes", "Practice questions", "Summarise key points", "Make flashcards"]
        } else if g.contains("essay") || g.contains("write") || g.contains("report") {
            return ["Brainstorm ideas", "Write outline", "Draft intro paragraph", "Edit & proofread"]
        } else if g.contains("project") || g.contains("assignment") {
            return ["Plan & research", "First draft", "Review criteria", "Final polish"]
        } else if g.contains("read") || g.contains("chapter") || g.contains("book") {
            return ["Read 10 pages", "Take notes", "Summarise section", "Review key vocab"]
        } else {
            // Generic scaffold
            return ["Get started", "Make progress", "Check in", "Wrap up"]
        }
    }

    private var canSave: Bool {
        !bigGoal.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // MARK: Goal field
                    VStack(alignment: .leading, spacing: 8) {
                        Label("What's your Big Goal?", systemImage: "target")
                            .font(.system(.headline, design: .rounded, weight: .semibold))

                        TextField("e.g. Study for Maths exam…", text: $bigGoal, axis: .vertical)
                            .lineLimit(2...4)
                            .font(.system(.body, design: .rounded))
                            .padding(14)
                            .background(Color.pageBG)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(goalFieldFocused ? Color.brand : Color.clear, lineWidth: 2)
                            )
                            .focused($goalFieldFocused)
                    }

                    // MARK: Break Down button
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        let generated = atomize(bigGoal)
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) {
                            sprints = generated
                            showingSprints = true
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "wand.and.stars")
                            Text("Break Down")
                                .fontWeight(.semibold)
                        }
                        .font(.system(.body, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(canSave ? Color.brand : Color.secondary.opacity(0.4))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(!canSave)

                    // MARK: Sprint List (animated reveal)
                    if showingSprints {
                        VStack(alignment: .leading, spacing: 12) {

                            Label("Sprints  •  \(sprints.count) steps", systemImage: "list.bullet.clipboard")
                                .font(.system(.headline, design: .rounded, weight: .semibold))
                                .transition(.move(edge: .top).combined(with: .opacity))

                            ForEach(Array(sprints.enumerated()), id: \.offset) { idx, sprint in
                                sprintRow(idx: idx, sprint: sprint)
                                    .transition(.slide)
                            }

                            // Add sprint input
                            HStack(spacing: 8) {
                                TextField("Add another sprint…", text: $newSprintText)
                                    .font(.system(.body, design: .rounded))
                                    .focused($newSprintFieldFocused)
                                    .submitLabel(.done)
                                    .onSubmit { addSprint() }

                                Button(action: addSprint) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title3)
                                        .foregroundColor(newSprintText.isEmpty ? .secondary : Color.brand)
                                }
                                .disabled(newSprintText.isEmpty)
                            }
                            .padding(12)
                            .background(Color.pageBG)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    Spacer(minLength: 20)
                }
                .padding(20)
            }
            .navigationTitle("New Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.secondary)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveGoal()
                    }
                    .font(.system(.body, design: .rounded, weight: .bold))
                    .foregroundColor(canSave ? Color.brand : .secondary)
                    .disabled(!canSave)
                }
            }
            .onAppear { goalFieldFocused = true }
        }
    }

    // MARK: - Sprint Row
    @ViewBuilder
    private func sprintRow(idx: Int, sprint: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "\(idx + 1).circle.fill")
                .foregroundColor(Color.brand)
                .font(.title3)

            TextField("Sprint \(idx + 1)", text: Binding(
                get: { sprints[idx] },
                set: { sprints[idx] = $0 }
            ))
            .font(.system(.body, design: .rounded))

            Button {
                withAnimation { _ = sprints.remove(at: idx) }
            } label: {
                Image(systemName: "minus.circle")
                    .foregroundColor(.red.opacity(0.7))
            }
        }
        .padding(12)
        .background(Color.pageBG)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Actions
    private func addSprint() {
        let text = newSprintText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        withAnimation { sprints.append(text) }
        newSprintText = ""
    }

    private func saveGoal() {
        let title = bigGoal.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        let filtered = sprints.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let task = TaskItem(title: title, sprints: filtered)
        store.addTask(task)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}

#Preview {
    AddGoalView()
        .environmentObject(TaskStore())
}
