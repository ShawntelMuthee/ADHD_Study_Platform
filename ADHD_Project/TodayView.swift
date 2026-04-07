//
//  TodayView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI

struct TodayView: View {

    @EnvironmentObject var store: TaskStore
    @EnvironmentObject var firebase: FirebaseManager

    // Lite Mode hides shadows and gradients for older device performance
    @State private var liteMode: Bool = false
    @State private var showingAddGoal: Bool = false

    // Haptic confirmation trigger
    @State private var hapticTrigger: UUID? = nil
    @State private var showConfetti: Bool = false

    @State private var showingProfile: Bool = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {

                // MARK: Background
                Color.pageBG
                    .ignoresSafeArea()

                // MARK: Task List
                ScrollView {
                    VStack(spacing: 14) {

                        if store.tasks.isEmpty {
                            emptyStateView
                        } else {
                            // Pending tasks first
                            if !store.pendingTasks.isEmpty {
                                sectionLabel("Active Goals")
                                ForEach(store.pendingTasks) { task in
                                    TaskCardView(task: task, liteMode: liteMode)
                                }
                            }

                            // Completed tasks
                            if !store.completedTasks.isEmpty {
                                sectionLabel("Completed ✓")
                                ForEach(store.completedTasks) { task in
                                    TaskCardView(task: task, liteMode: liteMode)
                                        .opacity(0.55)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 100) // safe space above FAB
                }

                // MARK: Floating Action Button
                Button {
                    showingAddGoal = true
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color.brand)
                            .frame(width: 60, height: 60)
                            .shadow(color: Color.brand.opacity(liteMode ? 0 : 0.45),
                                    radius: 10, x: 0, y: 5)
                        Image(systemName: "plus")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundColor(.white)
                    }
                }
                .padding(.trailing, 24)
                .padding(.bottom, 28)
                
                // MARK: Confetti Overlay
                ConfettiView(isTriggered: $showConfetti)
                    .allowsHitTesting(false)
            }
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showingProfile = true
                    } label: {
                        Image(systemName: "person.circle")
                            .font(.title3)
                            .foregroundColor(.brand)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 6) {
                        Image(systemName: liteMode ? "bolt.slash.fill" : "bolt.fill")
                            .font(.caption)
                            .foregroundColor(liteMode ? .secondary : .brand)
                        Toggle("Lite", isOn: $liteMode)
                            .toggleStyle(.switch)
                            .tint(Color.brand)
                            .labelsHidden()
                    }
                }
            }
            .sheet(isPresented: $showingAddGoal) {
                AddGoalView()
            }
            .sheet(isPresented: $showingProfile) {
                ProfileView()
                    .environmentObject(firebase)
            }
        }
        // Haptic feedback whenever a task is completed
        .sensoryFeedback(.impact, trigger: store.lastCompletedTaskID)
        .onChange(of: store.lastCompletedTaskID) {
            showConfetti = true
        }
    }

    // MARK: - Section Label
    @ViewBuilder
    private func sectionLabel(_ text: String) -> some View {
        HStack {
            Text(text)
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundColor(.secondary)
                .textCase(.uppercase)
            Spacer()
        }
        .padding(.horizontal, 4)
        .padding(.top, 6)
    }

    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 18) {
            Image(systemName: "sparkles")
                .font(.system(size: 56))
                .foregroundColor(Color.brand.opacity(0.6))
                .padding(.top, 60)
            Text("No goals yet!")
                .font(.system(.title2, design: .rounded, weight: .bold))
            Text("Tap the **+** button below\nto set your first goal.")
                .font(.system(.body, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

#Preview {
    TodayView()
        .environmentObject(TaskStore())
}
