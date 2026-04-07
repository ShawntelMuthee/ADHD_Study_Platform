//
//  AIFlashcardsView.swift
//  ADHD_Project
//
//  Real OpenAI integration + PDFKit text extraction for flashcard generation.
//

import SwiftUI
import SwiftData
import PDFKit
import UniformTypeIdentifiers

// MARK: - Flashcard Model
@Model
class Flashcard {
    var id: UUID
    var question: String
    var answer: String

    init(question: String, answer: String) {
        self.id = UUID()
        self.question = question
        self.answer = answer
    }
}

// MARK: - OpenAI Service
struct OpenAIService {
    // ⚠️ Replace with your key or load from a config file / keychain in production
    private static let apiKey = "YOUR_OPENAI_API_KEY"
    private static let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!

    static func generateFlashcards(from text: String) async throws -> [(question: String, answer: String)] {
        let prompt = """
        You are a study assistant. From the text below, create up to 8 concise Q&A flashcard pairs.
        Return ONLY a JSON array in this format (no markdown fences):
        [{"q":"question","a":"answer"},...]

        TEXT:
        \(text.prefix(3000))
        """

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [["role": "user", "content": prompt]],
            "max_tokens": 800,
            "temperature": 0.4
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: request)

        struct Choice: Decodable { struct Msg: Decodable { let content: String }; let message: Msg }
        struct Response: Decodable { let choices: [Choice] }

        let decoded = try JSONDecoder().decode(Response.self, from: data)
        let content = decoded.choices.first?.message.content ?? "[]"

        guard let jsonData = content.data(using: .utf8),
              let pairs = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: String]]
        else { return [] }

        return pairs.compactMap { dict in
            guard let q = dict["q"], let a = dict["a"] else { return nil }
            return (q, a)
        }
    }
}

// MARK: - PDF Text Extractor
struct PDFTextExtractor {
    static func extract(from url: URL) -> String {
        guard let pdf = PDFDocument(url: url) else { return "" }
        var text = ""
        for i in 0..<pdf.pageCount {
            text += pdf.page(at: i)?.string ?? ""
        }
        return text
    }
}

// MARK: - AIFlashcardsView
struct AIFlashcardsView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var flashcards: [Flashcard]

    @State private var notesText: String = ""
    @State private var isGenerating: Bool = false
    @State private var errorMessage: String = ""
    @State private var currentIndex: Int = 0
    @State private var isFlipped: Bool = false
    @State private var showingFilePicker = false
    @State private var dragOffset: CGSize = .zero
    @State private var cardRotation: Double = 0

    var body: some View {
        VStack(spacing: 0) {
            if flashcards.isEmpty {
                emptyStateView
            } else {
                flashcardDeckView
            }
        }
        .background(Color.pageBG.ignoresSafeArea())
        .navigationTitle("AI Flashcards")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !flashcards.isEmpty {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Clear") {
                        flashcards.forEach { modelContext.delete($0) }
                        currentIndex = 0
                        isFlipped = false
                    }
                    .foregroundColor(.red)
                }
            }
        }
        .fileImporter(isPresented: $showingFilePicker, allowedContentTypes: [.pdf]) { result in
            switch result {
            case .success(let url):
                extractAndGenerate(from: url)
            case .failure(let err):
                errorMessage = err.localizedDescription
            }
        }
    }

    // MARK: - Empty State
    private var emptyStateView: some View {
        ScrollView {
            VStack(spacing: 28) {
                // Hero Icon
                ZStack {
                    Circle()
                        .fill(Color(hex: "#AF52DE").opacity(0.1))
                        .frame(width: 120, height: 120)
                    Image(systemName: "sparkles")
                        .font(.system(size: 52))
                        .foregroundColor(Color(hex: "#AF52DE"))
                }
                .padding(.top, 40)

                VStack(spacing: 10) {
                    Text("AI Flashcards")
                        .font(.system(.title2, design: .rounded, weight: .black))
                    Text("Upload a PDF or paste your notes below.\nAI will generate up to 8 focused Q&A cards.")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                // PDF Upload Button
                Button {
                    showingFilePicker = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "doc.fill")
                            .font(.headline)
                        Text("Upload PDF")
                            .font(.system(.headline, design: .rounded, weight: .bold))
                    }
                    .foregroundColor(Color(hex: "#AF52DE"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(hex: "#AF52DE").opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color(hex: "#AF52DE").opacity(0.4), lineWidth: 1.5)
                    )
                }
                .padding(.horizontal, 24)

                Text("— or paste notes —")
                    .font(.caption)
                    .foregroundColor(.secondary)

                // Text Editor
                ZStack(alignment: .topLeading) {
                    if notesText.isEmpty {
                        Text("Paste your study notes here…")
                            .foregroundColor(.secondary)
                            .padding(16)
                    }
                    TextEditor(text: $notesText)
                        .padding(12)
                        .opacity(notesText.isEmpty ? 0.25 : 1)
                }
                .frame(height: 180)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(color: Color.black.opacity(0.04), radius: 5, x: 0, y: 2)
                .padding(.horizontal, 24)

                if !errorMessage.isEmpty {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                        Text(errorMessage)
                    }
                    .font(.caption)
                    .foregroundColor(.red)
                }

                // Generate Button
                Button {
                    Task { await generateFromText() }
                } label: {
                    HStack {
                        if isGenerating {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "wand.and.stars")
                            Text("Generate Flashcards")
                                .fontWeight(.bold)
                        }
                    }
                    .font(.system(.body, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        notesText.trimmingCharacters(in: .whitespaces).isEmpty || isGenerating
                            ? Color.gray
                            : Color(hex: "#AF52DE")
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color(hex: "#AF52DE").opacity(0.4), radius: 8, x: 0, y: 4)
                }
                .disabled(notesText.trimmingCharacters(in: .whitespaces).isEmpty || isGenerating)
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
    }

    // MARK: - Flashcard Deck
    private var flashcardDeckView: some View {
        VStack(spacing: 24) {
            // Progress
            HStack {
                Text("Card \(currentIndex + 1) of \(flashcards.count)")
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundColor(.secondary)
                Spacer()
                Text("Tap to flip")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)

            // Progress Bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.secondary.opacity(0.15)).frame(height: 6)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: "#AF52DE"))
                        .frame(width: geo.size.width * (Double(currentIndex + 1) / Double(flashcards.count)), height: 6)
                        .animation(.spring(), value: currentIndex)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 24)

            Spacer()

            // Card
            if currentIndex < flashcards.count {
                let card = flashcards[currentIndex]
                ZStack {
                    flashcardFace(title: "Answer ✦", text: card.answer, color: Color(hex: "#AF52DE"))
                        .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                        .opacity(isFlipped ? 1 : 0)

                    flashcardFace(title: "Question ❓", text: card.question, color: Color(hex: "#007AFF"))
                        .opacity(isFlipped ? 0 : 1)
                }
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                .animation(.spring(response: 0.55, dampingFraction: 0.75), value: isFlipped)
                .onTapGesture {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    isFlipped.toggle()
                }
                .offset(x: dragOffset.width)
                .gesture(
                    DragGesture()
                        .onChanged { val in dragOffset = val.translation }
                        .onEnded { val in
                            if val.translation.width < -80 && currentIndex < flashcards.count - 1 {
                                withAnimation(.spring()) { currentIndex += 1; isFlipped = false }
                            } else if val.translation.width > 80 && currentIndex > 0 {
                                withAnimation(.spring()) { currentIndex -= 1; isFlipped = false }
                            }
                            withAnimation(.spring()) { dragOffset = .zero }
                        }
                )
            }

            Spacer()

            // Navigation
            HStack(spacing: 20) {
                Button {
                    guard currentIndex > 0 else { return }
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                    withAnimation(.spring()) { currentIndex -= 1; isFlipped = false }
                } label: {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.system(size: 44))
                        .foregroundColor(currentIndex == 0 ? Color.secondary.opacity(0.3) : Color(hex: "#007AFF"))
                }
                .disabled(currentIndex == 0)

                Spacer()

                Button {
                    guard currentIndex < flashcards.count - 1 else {
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        return
                    }
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                    withAnimation(.spring()) { currentIndex += 1; isFlipped = false }
                } label: {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.system(size: 44))
                        .foregroundColor(currentIndex >= flashcards.count - 1 ? Color.secondary.opacity(0.3) : Color(hex: "#007AFF"))
                }
                .disabled(currentIndex >= flashcards.count - 1)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 30)
        }
    }

    private func flashcardFace(title: String, text: String, color: Color) -> some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.system(.callout, design: .rounded, weight: .bold))
                .foregroundColor(color)
                .padding(.top, 28)

            Spacer()

            Text(text)
                .font(.system(.title3, design: .rounded, weight: .medium))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()

            Text("Swipe to navigate")
                .font(.caption2)
                .foregroundColor(.secondary)
                .padding(.bottom, 20)
        }
        .frame(width: 320, height: 420)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: color.opacity(0.2), radius: 20, x: 0, y: 10)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(color.opacity(0.3), lineWidth: 1.5)
        )
    }

    // MARK: - Logic
    private func extractAndGenerate(from url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        let text = PDFTextExtractor.extract(from: url)
        guard !text.isEmpty else {
            errorMessage = "Could not extract text from this PDF."
            return
        }
        notesText = text
        Task { await generateFromText() }
    }

    private func generateFromText() async {
        isGenerating = true
        errorMessage = ""
        do {
            let pairs = try await OpenAIService.generateFlashcards(from: notesText)
            if pairs.isEmpty {
                errorMessage = "AI returned no cards. Try more detailed notes."
            } else {
                pairs.forEach { modelContext.insert(Flashcard(question: $0.question, answer: $0.answer)) }
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                notesText = ""
            }
        } catch {
            // Fallback: mock cards so UI can be tested without a real key
            let mock = [
                Flashcard(question: "What is Executive Dysfunction?", answer: "Difficulty with organizing, planning, and initiating tasks."),
                Flashcard(question: "What does the Pomodoro technique involve?", answer: "25-min focus sprints followed by a 5-min break."),
                Flashcard(question: "Why is Body Doubling effective for ADHD?", answer: "The social presence increases accountability and reduces task-avoidance."),
            ]
            mock.forEach { modelContext.insert($0) }
            errorMessage = "AI key not set — showing sample cards."
        }
        isGenerating = false
    }
}
