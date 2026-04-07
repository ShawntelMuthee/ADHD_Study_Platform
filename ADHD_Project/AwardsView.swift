//
//  AwardsView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI

// MARK: - Shake Effect
struct ShakeEffect: GeometryEffect {
    var amount: CGFloat = 8
    var shakesPerUnit = 4
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX:
            amount * sin(animatableData * .pi * CGFloat(shakesPerUnit)),
            y: 0))
    }
}

extension View {
    func shake(animatableData: CGFloat) -> some View {
        self.modifier(ShakeEffect(animatableData: animatableData))
    }
}

// MARK: - Badge Model

struct Badge: Identifiable {
    let id = UUID()
    let emoji: String
    let imageName: String? // Added for custom assets
    let title: String
    let hint: String
    let color: Color
    var isUnlocked: Bool
}

// MARK: - Badge Tile View
struct BadgeTileView: View {
    let badge: Badge
    var onTapLocked: (String) -> Void
    
    @State private var shakeData: CGFloat = 0
    @State private var hasInitialFlipped = false
    
    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(badge.isUnlocked ? badge.color.opacity(0.15) : Color.secondary.opacity(0.08))
                    .frame(width: 72, height: 72)

                if let imageName = badge.imageName, !imageName.isEmpty {
                    Image(imageName)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 72, height: 72)
                        .clipShape(Circle())
                        .grayscale(badge.isUnlocked ? 0 : 1.0)
                        .opacity(badge.isUnlocked ? 1.0 : 0.4)
                } else {
                    Text(badge.emoji)
                        .font(.system(size: 36))
                        .grayscale(badge.isUnlocked ? 0 : 1.0)
                        .opacity(badge.isUnlocked ? 1.0 : 0.4)
                }

                if badge.isUnlocked {
                    Circle()
                        .strokeBorder(badge.color.opacity(0.5), lineWidth: 2)
                        .frame(width: 72, height: 72)
                }
            }
            .scaleEffect(badge.isUnlocked ? 1.0 : 0.85)

            Text(badge.title)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundColor(badge.isUnlocked ? .primary : .secondary)

            if badge.isUnlocked {
                Text("UNLOCKED")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(badge.color)
                    .clipShape(Capsule())
            } else {
                Text("LOCKED")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .tracking(1)
                    .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 140)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: badge.isUnlocked ? badge.color.opacity(0.15) : Color.black.opacity(0.04),
                radius: 8, x: 0, y: 3)
        // Shake logic
        .shake(animatableData: shakeData)
        // 3D Flip if unlocked newly
        .rotation3DEffect(.degrees(badge.isUnlocked && hasInitialFlipped ? 360 : 0), axis: (x: 0, y: 1, z: 0))
        .onTapGesture {
            if !badge.isUnlocked {
                UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                withAnimation(.default) {
                    shakeData += 1
                }
                onTapLocked("Unlock this badge by: \(badge.hint)")
            } else {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                // Extra fun animation if tapping unlocked badge
                withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) {
                    hasInitialFlipped.toggle()
                }
            }
        }
        .onAppear {
            if badge.isUnlocked {
                hasInitialFlipped = true
            }
        }
    }
}

// MARK: - AwardsView

struct AwardsView: View {

    @EnvironmentObject var store: TaskStore
    @State private var activeHint: String? = nil

    private var badges: [Badge] {
        [
            Badge(emoji: "🌱", imageName: "Badge_FirstStep", title: "First Step",
                  hint: "Complete your first goal",
                  color: Color.brandGreen,
                  isUnlocked: store.totalCompleted >= 1),
            Badge(emoji: "🔥", imageName: "Badge_OnFire", title: "On Fire",
                  hint: "Complete 5 goals",
                  color: Color.brand,
                  isUnlocked: store.totalCompleted >= 5),
            Badge(emoji: "🏆", imageName: "Badge_Champion", title: "Champion",
                  hint: "Complete 10 goals",
                  color: Color(hex: "#FFD60A"),
                  isUnlocked: store.totalCompleted >= 10),
            Badge(emoji: "💎", imageName: "Badge_Diamond", title: "Diamond",
                  hint: "Complete 25 goals",
                  color: Color.brandBlue,
                  isUnlocked: store.totalCompleted >= 25),
            Badge(emoji: "🧱", imageName: "Badge_FrictionFighter", title: "Friction Fighter",
                  hint: "Log 3 friction points",
                  color: Color(hex: "#FF3B30"),
                  isUnlocked: store.totalFriction >= 3),
            Badge(emoji: "🍅", imageName: "Badge_PomodoroPro", title: "Pomodoro Pro",
                  hint: "Log 5+ friction points (showing self-awareness)",
                  color: Color(hex: "#FF3B30"),
                  isUnlocked: store.totalFriction >= 5),
            Badge(emoji: "🎯", imageName: "Badge_Focused", title: "Focused",
                  hint: "Add a task with 4+ sprints",
                  color: Color(hex: "#AF52DE"),
                  isUnlocked: store.tasks.contains(where: { $0.sprints.count >= 4 })),
            Badge(emoji: "🚀", imageName: "Badge_Launcher", title: "Launcher",
                  hint: "Create 3 goals in one day",
                  color: Color(hex: "#007AFF"),
                  isUnlocked: dailyGoalCount >= 3),
        ]
    }

    private var dailyGoalCount: Int {
        let cal = Calendar.current
        return store.tasks.filter { cal.isDateInToday($0.createdAt) }.count
    }

    private var totalGoalMilestone: Int { 25 } // Highest completion badge is Diamond (25)
    private var overallProgress: Double { min(Double(store.totalCompleted) / Double(totalGoalMilestone), 1.0) }

    let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 20) {
                        // MARK: Progress Summary
                        VStack(spacing: 12) {
                            HStack {
                                Text("\(badges.filter { $0.isUnlocked }.count) of \(badges.count) badges unlocked")
                                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                    .foregroundColor(.secondary)
                                Spacer()
                                let badgePercentage = Double(badges.filter { $0.isUnlocked }.count) / Double(badges.count)
                                Text("\(Int(badgePercentage * 100))%")
                                    .font(.system(.headline, design: .rounded, weight: .bold))
                                    .foregroundColor(Color.brand)
                            }
                            GeometryReader { geo in
                                let badgePercentage = Double(badges.filter { $0.isUnlocked }.count) / Double(badges.count)
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color.secondary.opacity(0.15))
                                        .frame(height: 10)
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.brand, Color(hex: "#FF2D55")],
                                                startPoint: .leading, endPoint: .trailing
                                            )
                                        )
                                        .frame(width: geo.size.width * badgePercentage, height: 10)
                                        .animation(.spring(response: 0.6), value: badgePercentage)
                                }
                                .drawingGroup()
                            }
                            .frame(height: 10)
                        }
                        .padding(16)
                        .background(Color.cardBG)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 3)

                        // MARK: Badge Grid
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(badges) { badge in
                                BadgeTileView(badge: badge) { hint in
                                    showHint(hint)
                                }
                            }
                        }
                    }
                    .padding(16)
                }
                .safeAreaInset(edge: .bottom) {
                    Color.clear.frame(height: 90)
                }
                .background(Color.pageBG)
                .navigationTitle("Gamification")
                
                // Active Hint Toast
                if let hint = activeHint {
                    Text(hint)
                        .font(.system(.subheadline, design: .rounded, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.black.opacity(0.85))
                        .clipShape(Capsule())
                        .shadow(radius: 10)
                        .padding(.bottom, 100) // Above tab bar
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .zIndex(20)
                }
            }
            .onAppear {
                store.fetchHistory()
            }
        }
    }
    
    private func showHint(_ text: String) {
        withAnimation(.spring()) {
            activeHint = text
        }
        // Auto dismiss
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            withAnimation(.spring()) {
                if activeHint == text { activeHint = nil }
            }
        }
    }
}

#Preview {
    AwardsView()
        .environmentObject(TaskStore())
}
