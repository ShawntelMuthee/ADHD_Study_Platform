//
//  LibraryView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI

// MARK: - Strategy Card Model

struct StrategyCard: Identifiable, Hashable {
    let id = UUID()
    let emoji: String
    let imageName: String? // Added for custom assets
    let title: String
    let tip: String
    let color: Color
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: StrategyCard, rhs: StrategyCard) -> Bool {
        return lhs.id == rhs.id
    }
}

private let strategies: [StrategyCard] = [
    StrategyCard(emoji: "🍅", imageName: "Pomodoro", title: "Pomodoro Method",
                 tip: "Work for 25 min, break for 5. After 4 rounds, take a 15-min long break.",
                 color: Color(hex: "#FF9500")),
    StrategyCard(emoji: "🗺️", imageName: "Brain Dump", title: "Brain Dump",
                 tip: "Write every thought in your head for 5 minutes. Then organise them into tasks.",
                 color: Color(hex: "#007AFF")),
    StrategyCard(emoji: "⚓", imageName: "Body Doubling", title: "Body Doubling",
                 tip: "Work alongside another person (in-person or video call) to stay anchored.",
                 color: Color(hex: "#34C759")),
    StrategyCard(emoji: "🤖", imageName: "Flashcards", title: "AI Flashcards",
                 tip: "Upload your notes to instantly generate an AI flashcard deck.",
                 color: Color(hex: "#AF52DE")),
    StrategyCard(emoji: "📌", imageName: "chunking", title: "Chunking",
                 tip: "Break any task into steps that take less than 15 minutes each. Use the Break Down button.",
                 color: Color(hex: "#FF2D55")),
    StrategyCard(emoji: "🎯", imageName: "One thing rule", title: "One Thing Rule",
                 tip: "Pick only ONE goal for this session. Write it at the top of a sticky note.",
                 color: Color(hex: "#FF9500")),
    StrategyCard(emoji: "🏃", imageName: "Movement Break", title: "Movement Break",
                 tip: "Stand up and walk for 2 minutes between Pomodoros. Movement resets focus.",
                 color: Color(hex: "#34C759")),
    StrategyCard(emoji: "✍️", imageName: "Open Loop", title: "Open Loop",
                 tip: "End a session mid-sentence so your brain automatically wants to return to finish the task.",
                 color: Color(hex: "#007AFF")),
    StrategyCard(emoji: "🪴", imageName: nil, title: "Focus Garden",
                 tip: "Grow a digital garden by completing Pomodoro sessions. Earn coins for new timer skins.",
                 color: Color(hex: "#34C759")),
]

// MARK: - LibraryView

struct LibraryView: View {

    @Namespace private var namespace
    @State private var showChunkingSheet = false
    let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                // Parallax Header
                GeometryReader { geo in
                    let offset = geo.frame(in: .global).minY
                    let isScrollingDown = offset > 0
                    
                    Text("Library")
                        .font(.system(size: isScrollingDown ? 34 + offset/10 : 34, weight: .bold, design: .rounded))
                        .offset(y: isScrollingDown ? -offset : .zero)
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 50)
                .padding(.top, 10)
                
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(strategies) { card in
                        if card.title == "Chunking" {
                            Button {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                showChunkingSheet = true
                            } label: {
                                strategyTile(card)
                            }
                            .buttonStyle(PlainButtonStyle())
                        } else {
                            NavigationLink(value: card) {
                                if #available(iOS 18.0, *) {
                                    strategyTile(card)
                                        .matchedTransitionSource(id: card.id, in: namespace)
                                } else {
                                    strategyTile(card)
                                }
                            }
                            .buttonStyle(PlainButtonStyle())
                            .simultaneousGesture(TapGesture().onEnded {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            })
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .safeAreaInset(edge: .bottom) {
                // Fixed bottom padding for Tab Bar
                Color.clear.frame(height: 90)
            }
            .background(Color.pageBG.ignoresSafeArea())
            .navigationBarHidden(true)
            .navigationDestination(for: StrategyCard.self) { card in
                if #available(iOS 18.0, *) {
                    strategyFullScreenDetail(card)
                        .navigationTransition(.zoom(sourceID: card.id, in: namespace))
                } else {
                    strategyFullScreenDetail(card)
                }
            }
            .sheet(isPresented: $showChunkingSheet) {
                AddGoalView()
            }
        }
    }

    @ViewBuilder
    private func strategyTile(_ card: StrategyCard) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                if let imageName = card.imageName, !imageName.isEmpty {
                    Image(imageName)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    Text(card.emoji)
                        .font(.system(size: 36))
                        .padding(10)
                        .background(card.color.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .frame(width: 56, height: 56)

            Text(card.title)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundColor(.primary)
                .lineLimit(2)

            Text(card.tip)
                .font(.system(.caption, design: .rounded))
                .foregroundColor(.secondary)
                .lineLimit(3)
            
            Spacer()
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 3)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(card.color.opacity(0.3), lineWidth: 1.5)
        )
    }

    // MARK: - Expanded Content Wrapper
    @ViewBuilder
    private func strategyFullScreenDetail(_ card: StrategyCard) -> some View {
        VStack(spacing: 0) {
            // Header with Expansion Animation support
            HStack(alignment: .top) {
                ZStack {
                    if let imageName = card.imageName, !imageName.isEmpty {
                        Image(imageName)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 80, height: 80)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    } else {
                        Text(card.emoji)
                            .font(.system(size: 60))
                    }
                }
                .frame(width: 80, height: 80)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text(card.title)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                    Text(card.tip)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundColor(.secondary)
                }
                .padding(.leading, 12)
                
                Spacer()
            }
            .padding(20)
            .background(card.color.opacity(0.1))

            // Detailed Functional View
            Group {
                if card.title == "Pomodoro Method" {
                    TimerView(task: TaskItem(title: "Pomodoro Focus session", sprints: []))
                } else if card.title == "Brain Dump" || card.title == "Open Loop" {
                    OpenLoopView()
                } else if card.title == "Body Doubling" {
                    CollaborativeSessionView() 
                } else if card.title == "AI Flashcards" {
                    AIFlashcardsView()
                } else if card.title == "One Thing Rule" {
                    OneThingView()
                } else if card.title == "Movement Break" {
                    MovementBreakView()
                } else if card.title == "Focus Garden" {
                    FocusGardenView()
                } else {
                    Spacer()
                }
            }
        }
        .background(Color.pageBG)
        .navigationTitle(card.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    LibraryView()
        .environmentObject(TaskStore())
}
