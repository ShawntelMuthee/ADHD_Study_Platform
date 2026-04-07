//
//  HistoryHubView.swift
//  ADHD_Project
//
//  Premium History Hub with timeline UI, sorted data, and Firestore-backed brain dumps.
//

import SwiftUI

struct HistoryHubView: View {
    @EnvironmentObject var store: TaskStore
    @EnvironmentObject var firebase: FirebaseManager

    @State private var selectedDate: Date = Date()
    @State private var brainDumps: [FirebaseManager.BrainDumpData] = []
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // MARK: - Calendar Picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Filter by Date")
                            .font(.system(.caption, design: .rounded, weight: .semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 4)

                        DatePicker("", selection: $selectedDate, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .tint(Color.brand)
                            .padding(12)
                            .background(Color.cardBG)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: Color.black.opacity(0.04), radius: 5, x: 0, y: 2)
                    }

                    // MARK: - Stats Strip
                    let filteredTasks   = store.historyTasks.filter { Calendar.current.isDate($0.createdAt, inSameDayAs: selectedDate) && $0.isComplete }
                    let filteredFriction = store.historyFrictionPoints.filter { Calendar.current.isDate($0.timestamp, inSameDayAs: selectedDate) }
                    let filteredDumps   = brainDumps.filter { Calendar.current.isDate($0.timestamp ?? Date.distantPast, inSameDayAs: selectedDate) }

                    HStack(spacing: 0) {
                        statChip(label: "Completed", value: "\(filteredTasks.count)", color: .brandGreen)
                        Divider().frame(height: 40)
                        statChip(label: "Friction", value: "\(filteredFriction.count)", color: Color(hex: "#FF3B30"))
                        Divider().frame(height: 40)
                        statChip(label: "Brain Dumps", value: "\(filteredDumps.count)", color: .brandBlue)
                    }
                    .background(Color.cardBG)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.black.opacity(0.04), radius: 5, x: 0, y: 2)

                    // MARK: - Completed Tasks
                    sectionCard(title: "✅ Completed Tasks", color: .brandGreen) {
                        if filteredTasks.isEmpty {
                            emptyRow("No tasks completed on this day.")
                        } else {
                            ForEach(filteredTasks.sorted(by: { $0.createdAt > $1.createdAt })) { task in
                                taskRow(task)
                                if task.id != filteredTasks.last?.id { Divider() }
                            }
                        }
                    }

                    // MARK: - Friction / Effort Map
                    sectionCard(title: "🧱 Effort Map", color: Color(hex: "#FF3B30")) {
                        if filteredFriction.isEmpty {
                            emptyRow("No friction points logged.")
                        } else {
                            ForEach(filteredFriction.sorted(by: { $0.timestamp > $1.timestamp })) { fp in
                                frictionRow(fp)
                                if fp.id != filteredFriction.last?.id { Divider() }
                            }
                        }
                    }

                    // MARK: - Brain Dumps / Open Loops
                    sectionCard(title: "🌀 Open Loops", color: .brandBlue) {
                        if filteredDumps.isEmpty {
                            emptyRow("No brain dumps recorded.")
                        } else {
                            ForEach(filteredDumps.sorted(by: { ($0.timestamp ?? .distantPast) > ($1.timestamp ?? .distantPast) })) { dump in
                                brainDumpRow(dump)
                                if dump.id != filteredDumps.last?.id { Divider() }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color.pageBG.ignoresSafeArea())
            .navigationTitle("History Hub")
            .navigationBarTitleDisplayMode(.large)
            .overlay {
                if isLoading {
                    ProgressView("Loading…")
                        .padding(20)
                        .background(Material.regular)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .onAppear(perform: loadData)
            .onChange(of: selectedDate) { _, _ in loadData() }
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func sectionCard<Content: View>(title: String, color: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title)
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundColor(color)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(color.opacity(0.06))

            VStack(alignment: .leading, spacing: 8) {
                content()
            }
            .padding(14)
        }
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.04), radius: 5, x: 0, y: 2)
    }

    private func emptyRow(_ text: String) -> some View {
        Text(text)
            .font(.system(.subheadline, design: .rounded))
            .foregroundColor(.secondary)
            .padding(.vertical, 6)
    }

    private func taskRow(_ task: TaskItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.brandGreen)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                Text("\(task.sprints.count) sprints · \(task.createdAt.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private func frictionRow(_ fp: FrictionPoint) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(Color(hex: "#FF3B30"))
            VStack(alignment: .leading, spacing: 2) {
                Text(fp.taskTitle)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                if !fp.note.isEmpty {
                    Text(fp.note)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private func brainDumpRow(_ dump: FirebaseManager.BrainDumpData) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "brain")
                .foregroundColor(.brandBlue)
            VStack(alignment: .leading, spacing: 2) {
                Text(dump.note)
                    .font(.system(.subheadline, design: .rounded))
                    .lineLimit(3)
                if let ts = dump.timestamp {
                    Text(ts.formatted(date: .omitted, time: .shortened))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private func statChip(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(.title2, design: .rounded, weight: .black))
                .foregroundColor(color)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private func loadData() {
        isLoading = true
        store.fetchHistory()
        Task {
            brainDumps = (try? await firebase.fetchBrainDumps()) ?? []
            isLoading = false
        }
    }
}
