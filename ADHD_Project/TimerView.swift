//
//  TimerView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI
import Combine

// MARK: - Tomato Pie Shape
struct TomatoPieShape: Shape {
    var remainingRatio: Double
    
    var animatableData: Double {
        get { remainingRatio }
        set { remainingRatio = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        path.move(to: center)
        path.addArc(center: center, radius: radius, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * remainingRatio), clockwise: false)
        path.closeSubpath()
        return path
    }
}

// MARK: - Pomodoro Engine

@MainActor
final class PomodoroEngine: ObservableObject {

    // MARK: State
    @Published var phase: PomodoroPhase = .work
    @Published var secondsRemaining: Int = PomodoroPhase.work.duration
    @Published var isRunning: Bool = false
    @Published var session: Int = 1          // which pomodoro (resets every 4)
    @Published var pomodoroCount: Int = 0    // total pomodoros completed this task

    private var timer: Timer?
    var onPhaseComplete: ((PomodoroPhase) -> Void)?

    // MARK: Computed
    var remainingRatio: Double {
        let total = Double(phase.duration)
        return Double(secondsRemaining) / total
    }

    var timeString: String {
        let m = secondsRemaining / 60
        let s = secondsRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }

    var phaseColor: Color {
        Color(hex: phase.tintColor)
    }

    // MARK: Controls
    func start(taskTitle: String) {
        isRunning = true
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        RunLoop.current.add(timer!, forMode: .common)
        
        // Start Live Activity
        LiveActivityManager.shared.startActivity(
            title: taskTitle,
            durationInSeconds: secondsRemaining,
            phase: phase.rawValue,
            colorHex: phase.tintColor
        )
    }

    func pause() {
        isRunning = false
        timer?.invalidate()
        timer = nil
        
        // Stop the dynamic island counting since we paused
        LiveActivityManager.shared.endActivity()
    }

    func reset() {
        pause()
        secondsRemaining = phase.duration
    }

    func skip() {
        pause()
        advancePhase()
    }

    // MARK: Internal
    private func tick() {
        guard secondsRemaining > 0 else {
            pause()
            onPhaseComplete?(phase)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            advancePhase()
            return
        }
        secondsRemaining -= 1
    }

    private func advancePhase() {
        switch phase {
        case .work:
            pomodoroCount += 1
            session += 1
            // Every 4th pomodoro → long break
            if pomodoroCount % 4 == 0 {
                phase = .longBreak
            } else {
                phase = .shortBreak
            }
        case .shortBreak, .longBreak:
            phase = .work
        }
        secondsRemaining = phase.duration
    }
}

// MARK: - TimerView

struct TimerView: View {

    @EnvironmentObject var store: TaskStore
    @Environment(\.dismiss) private var dismiss

    let task: TaskItem

    @StateObject private var engine = PomodoroEngine()
    @StateObject private var garden = GardenStore()
    @State private var showStuckAlert: Bool = false
    @State private var stuckNote: String = ""
    @State private var showStuckConfirmation: Bool = false
    @State private var noisePlaying: Bool = false

    private var skinColor: Color {
        allSkins.first(where: { $0.id == garden.activeSkin })?.color ?? Color(hex: "#FF3B30")
    }

    var body: some View {
        ZStack {
            Color.pageBG.ignoresSafeArea()

            VStack(spacing: 0) {

                // MARK: Top Controls
                HStack {
                    Spacer()
                    // Noise toggle
                    Button {
                        FocusAudioEngine.shared.toggle()
                        noisePlaying = FocusAudioEngine.shared.isPlaying
                        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: noisePlaying ? "speaker.wave.3.fill" : "speaker.slash.fill")
                            Text("Noise")
                                .font(.system(.caption, design: .rounded, weight: .bold))
                        }
                        .foregroundColor(noisePlaying ? engine.phaseColor : .secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(noisePlaying ? engine.phaseColor.opacity(0.12) : Color.black.opacity(0.05))
                        .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                
                // Session dots
                HStack(spacing: 6) {
                    ForEach(1...4, id: \.self) { i in
                        Circle()
                            .fill(i <= (engine.pomodoroCount % 4 == 0 && engine.pomodoroCount > 0 ? 4 : engine.pomodoroCount % 4)
                                  ? engine.phaseColor : Color.secondary.opacity(0.25))
                            .frame(width: 8, height: 8)
                    }
                }
                .padding(.top, 10)

                Spacer()

                // MARK: The "Tomato"
                ZStack(alignment: .top) {
                    
                    // The Leaf
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 40))
                        .foregroundColor(Color(hex: "#34C759"))
                        .offset(y: -25)
                        .zIndex(2)

                    // The Tomato Body shadow
                    Circle()
                        .fill(Color.black.opacity(0.05))
                        .frame(width: 260, height: 260)
                        .scaleEffect(x: 1.1, y: 0.95)
                        .zIndex(0)

                    // The Wiping Sector Timer
                    TomatoPieShape(remainingRatio: engine.remainingRatio)
                        .fill(skinColor) // Uses active skin color from Awards Shop
                        .frame(width: 260, height: 260)
                        .scaleEffect(x: 1.1, y: 0.95) // Slightly squashed tomato shape
                        .animation(.linear(duration: 0.5), value: engine.remainingRatio)
                        .zIndex(1)

                    // Time label inside the tomato
                    VStack(spacing: 4) {
                        Text(engine.timeString)
                            .font(.system(size: 58, weight: .black, design: .monospaced))
                            .foregroundColor(.white) // White text on red tomato
                            .contentTransition(.numericText())

                        Text(engine.phase.rawValue.uppercased())
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .foregroundColor(.white.opacity(0.8))
                            .tracking(2)
                    }
                    .padding(.top, 95)
                    .zIndex(3)
                }
                // Jiggle phase animator for the last 10 seconds
                .phaseAnimator([0, 4, -4, 0], trigger: engine.secondsRemaining) { content, phase in
                    content.rotationEffect(.degrees((engine.isRunning && engine.secondsRemaining <= 10 && engine.secondsRemaining > 0) ? Double(phase) : 0))
                }

                Spacer()

                // MARK: Controls
                HStack(spacing: 28) {
                    circleButton(icon: "arrow.counterclockwise", color: .secondary, size: 50) {
                        engine.reset()
                    }

                    circleButton(
                        icon: engine.isRunning ? "pause.fill" : "play.fill",
                        color: engine.phaseColor,
                        size: 72
                    ) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        engine.isRunning ? engine.pause() : engine.start(taskTitle: task.title)
                    }
                    .shadow(color: engine.phaseColor.opacity(0.4), radius: 14, x: 0, y: 6)

                    circleButton(icon: "forward.end.fill", color: .secondary, size: 50) {
                        engine.skip()
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: engine.isRunning)

                Spacer()

                // MARK: I'm Stuck Button
                if engine.phase == .work {
                    Button {
                        showStuckAlert = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "hand.raised.fill")
                            Text("I'm Stuck")
                                .fontWeight(.semibold)
                        }
                        .font(.system(.body, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(hex: "#FF3B30"))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal, 40)
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                Spacer(minLength: 36)
            }

            // Overlay for Friction Confirmation
            if showStuckConfirmation {
                VStack(spacing: 8) {
                    Spacer()
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.white)
                        Text("Friction point logged")
                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(Color(hex: "#FF3B30").opacity(0.92))
                    .clipShape(Capsule())
                    .shadow(radius: 8)
                    .padding(.bottom, 40)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(10)
            }
        }
        .alert("What's blocking you?", isPresented: $showStuckAlert, actions: {
            TextField("Describe the blocker (optional)", text: $stuckNote)
            Button("Log It", role: .none) { logFriction() }
            Button("Cancel", role: .cancel) { stuckNote = "" }
        }, message: {
            Text("This helps you spot patterns in your friction points.")
        })
        .onDisappear { 
            engine.pause() 
            FocusAudioEngine.shared.stop()
        }
        .onAppear {
            engine.onPhaseComplete = { phase in
                if phase == .work {
                    garden.recordSession()
                }
            }
        }
    }

    // MARK: - Circle Button Helper
    @ViewBuilder
    private func circleButton(icon: String, color: Color, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.12))
                    .frame(width: size, height: size)
                Image(systemName: icon)
                    .font(.system(size: size * 0.35, weight: .bold))
                    .foregroundColor(color)
            }
        }
    }

    // MARK: - Log Friction
    private func logFriction() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        let fp = FrictionPoint(
            taskTitle: task.title,
            note: stuckNote.trimmingCharacters(in: .whitespaces),
            pomodoroSession: engine.pomodoroCount + 1
        )
        store.addFrictionPoint(fp)
        stuckNote = ""
        withAnimation(.spring()) { showStuckConfirmation = true }
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            withAnimation { showStuckConfirmation = false }
        }
    }
}

#Preview {
    let store = TaskStore()
    let task = TaskItem(title: "Study for Maths exam",
                        sprints: ["Review notes", "Practice questions"])
    return TimerView(task: task)
        .environmentObject(store)
}
