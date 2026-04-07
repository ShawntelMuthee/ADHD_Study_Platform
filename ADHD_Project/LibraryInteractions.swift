//
//  LibraryInteractions.swift
//  ADHD_Project
//
//  Created by AI Assistant.
//

import SwiftUI
import Combine

// MARK: - Open Loop / Brain Dump
struct OpenLoopView: View {
    @State private var text: String = ""
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Brain Dump")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
            }
            .padding([.horizontal, .top], 20)
            
            TextEditor(text: $text)
                .focused($isFocused)
                .padding(12)
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal, 20)
            
            Button {
                guard !text.isEmpty else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                let noteToSave = text
                Task {
                    try? await FirebaseManager.shared.saveBrainDump(note: noteToSave)
                }
                text = ""
                dismiss()
            } label: {
                Text("Save & Close")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(hex: "#007AFF"))
                    .cornerRadius(12)
            }
            .padding(20)
        }
        .background(Color.pageBG) // Ensure full background
        .onAppear {
            isFocused = true
        }
    }
}

// MARK: - Body Doubling
struct BodyDoublingView: View {
    @Environment(\.dismiss) var dismiss
    @State private var isNoisePlaying = false
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack {
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
                .padding()
                
                Spacer()
                
                Image(systemName: "person.crop.circle.badge.plus")
                    .font(.system(size: 80))
                    .foregroundColor(Color(hex: "#34C759"))
                    .padding()
                
                Text("Virtual Study Partner")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .foregroundColor(.white)
                
                Text("Working quietly beside you...")
                    .foregroundColor(.gray)
                    .padding(.bottom, 40)
                
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    isNoisePlaying.toggle()
                    if isNoisePlaying {
                        FocusAudioEngine.shared.toggle()
                    } else {
                        FocusAudioEngine.shared.stop()
                    }
                } label: {
                    HStack {
                        Image(systemName: isNoisePlaying ? "speaker.wave.3.fill" : "speaker.slash.fill")
                        Text(isNoisePlaying ? "Pause Brown Noise" : "Play Brown Noise")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(Color(hex: "#34C759").opacity(0.3))
                    .cornerRadius(12)
                }
                
                Spacer()
            }
        }
        .onDisappear {
            FocusAudioEngine.shared.stop()
        }
    }
}

// MARK: - Distraction Sweep
struct DistractionSweepView: View {
    @Environment(\.dismiss) var dismiss
    @State private var checks = [false, false, false, false]
    let items = [
        "Flip phone face down",
        "Mute non-essential notifications",
        "Clear immediate desk area",
        "Get a glass of water"
    ]
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("Distraction Sweep")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            
            VStack(spacing: 16) {
                ForEach(0..<items.count, id: \.self) { idx in
                    Button {
                        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                        withAnimation {
                            checks[idx].toggle()
                        }
                    } label: {
                        HStack {
                            Image(systemName: checks[idx] ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(checks[idx] ? Color(hex: "#AF52DE") : .gray)
                                .font(.title3)
                            Text(items[idx])
                                .font(.body)
                                .strikethrough(checks[idx])
                                .foregroundColor(checks[idx] ? .gray : .primary)
                            Spacer()
                        }
                        .padding()
                        .background(Color.secondary.opacity(0.05))
                        .cornerRadius(12)
                    }
                }
            }
            .padding(.horizontal)
            
            Spacer()
            
            let allDone = checks.allSatisfy { $0 }
            Button {
                if allDone {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    dismiss()
                }
            } label: {
                Text("Start Focusing")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(allDone ? Color(hex: "#AF52DE") : Color.gray)
                    .cornerRadius(12)
            }
            .disabled(!allDone)
            .padding()
        }
        .background(Color.pageBG)
    }
}

// MARK: - One Thing Rule
struct OneThingView: View {
    @EnvironmentObject var store: TaskStore
    @Environment(\.dismiss) var dismiss
    @State private var goal: String = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        ZStack {
            Color(hex: "#FF9500").ignoresSafeArea() // Orange focus background
            
            VStack {
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
                .padding()
                
                Spacer()
                
                Text("THE ONE THING")
                    .font(.system(.caption, design: .rounded, weight: .black))
                    .tracking(4)
                    .foregroundColor(.white.opacity(0.8))
                
                TextField("What is your single focus?", text: $goal)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .focused($isFocused)
                    .padding()
                
                Spacer()
                
                Button {
                    guard !goal.isEmpty else { return }
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    store.addTask(TaskItem(title: goal, sprints: []))
                    dismiss()
                } label: {
                    Text("Commit")
                        .font(.headline)
                        .foregroundColor(Color(hex: "#FF9500"))
                        .padding(.horizontal, 40)
                        .padding(.vertical, 16)
                        .background(Color.white)
                        .clipShape(Capsule())
                        .opacity(goal.isEmpty ? 0.5 : 1)
                }
                .disabled(goal.isEmpty)
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isFocused = true
            }
        }
    }
}

// MARK: - Movement Break
struct MovementBreakView: View {
    @Environment(\.dismiss) var dismiss
    @State private var timeRemaining = 300 // 5 minutes
    @State private var isPulsing = false
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var timeString: String {
        let m = timeRemaining / 60
        let s = timeRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }
    
    var body: some View {
        ZStack {
            Color(hex: "#34C759").opacity(0.15).ignoresSafeArea()
            
            VStack {
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                
                Spacer()
                
                ZStack {
                    Circle()
                        .fill(Color(hex: "#34C759").opacity(0.3))
                        .frame(width: isPulsing ? 300 : 200)
                        .animation(.easeInOut(duration: 4).repeatForever(autoreverses: true), value: isPulsing)
                        .drawingGroup()
                    
                    Circle()
                        .fill(Color(hex: "#34C759").opacity(0.6))
                        .frame(width: 200, height: 200)
                    
                    Text(timeString)
                        .font(.system(size: 48, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                }
                
                Text("Breathe...")
                    .font(.system(.title2, design: .rounded, weight: .medium))
                    .foregroundColor(Color(hex: "#34C759"))
                    .padding(.top, 40)
                
                Spacer()
            }
        }
        .onAppear {
            isPulsing = true
        }
        .onReceive(timer) { _ in
            if timeRemaining > 0 {
                timeRemaining -= 1
            } else {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                dismiss()
            }
        }
    }
}
