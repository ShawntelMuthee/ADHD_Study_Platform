//
//  CollaborativeSessionView.swift
//  ADHD_Project
//
//  Body Doubling with real-time PDF page sync via Firestore.
//

import SwiftUI
import FirebaseFirestore
import PDFKit
import UniformTypeIdentifiers

// MARK: - Collaborative Session View
struct CollaborativeSessionView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var firebase: FirebaseManager

    var initialSessionId: String? = nil

    @State private var sessionId: String? = nil
    @State private var hostNotes: String = ""
    @State private var isHost: Bool = false
    @State private var activeUsers: [String] = []
    @State private var showInviteSheet = false

    // PDF Sharing
    @State private var showPDFPicker = false
    @State private var pdfURL: URL? = nil
    @State private var currentPage: Int = 0          // synced page
    @State private var pdfDocument: PDFDocument? = nil

    var body: some View {
        VStack(spacing: 0) {
            if let id = sessionId {
                activeSessionView(id: id)
            } else {
                startJoinView
            }
        }
        .background(Color.pageBG.ignoresSafeArea())
        .navigationTitle("Body Doubling")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if sessionId != nil && isHost {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 14) {
                        Button { showPDFPicker = true } label: {
                            Image(systemName: "doc.fill")
                        }
                        Button { showInviteSheet = true } label: {
                            Image(systemName: "person.badge.plus")
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showInviteSheet) { UserSearchView() }
        .fileImporter(isPresented: $showPDFPicker, allowedContentTypes: [.pdf]) { result in
            if case .success(let url) = result {
                loadPDF(url)
            }
        }
        .onAppear {
            if let id = initialSessionId {
                sessionId = id
                isHost = false
                listenToSession(id)
            }
        }
    }

    // MARK: - Start / Join
    private var startJoinView: some View {
        VStack(spacing: 28) {
            Spacer()

            ZStack {
                Circle().fill(Color(hex: "#34C759").opacity(0.08)).frame(width: 130, height: 130)
                Image(systemName: "person.2.fill")
                    .font(.system(size: 56))
                    .foregroundColor(Color(hex: "#34C759"))
            }

            VStack(spacing: 8) {
                Text("Collaborative Body Doubling")
                    .font(.system(.title2, design: .rounded, weight: .black))
                Text("Work alongside friends to stay anchored.\nShare notes and PDFs in real-time.")
                    .multilineTextAlignment(.center)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 32)
            }

            Button {
                startNewSession()
            } label: {
                HStack {
                    Image(systemName: "play.fill")
                    Text("Start New Session")
                        .fontWeight(.bold)
                }
                .font(.system(.body, design: .rounded))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color(hex: "#34C759"))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: Color(hex: "#34C759").opacity(0.4), radius: 10, x: 0, y: 5)
            }
            .padding(.horizontal, 40)

            Spacer()
        }
    }

    // MARK: - Active Session
    private func activeSessionView(id: String) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                // Status Banner
                HStack {
                    Circle().fill(Color(hex: "#34C759")).frame(width: 10, height: 10)
                    Text("Session Active · \(activeUsers.count) anchored")
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .foregroundColor(Color(hex: "#34C759"))
                    Spacer()
                    Text(id)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                .padding(14)
                .background(Color.cardBG)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                // Shared Notes
                VStack(alignment: .leading, spacing: 8) {
                    Text(isHost ? "Your Shared Notes" : "Host's Shared Notes")
                        .font(.system(.callout, design: .rounded, weight: .bold))

                    if isHost {
                        TextEditor(text: $hostNotes)
                            .padding(10)
                            .background(Color.secondary.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .frame(minHeight: 160)
                            .onChange(of: hostNotes) { _, newValue in
                                syncNotes(newValue)
                            }
                    } else {
                        Text(hostNotes.isEmpty ? "Waiting for host to add notes…" : hostNotes)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.secondary.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(16)
                .background(Color.cardBG)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                // Shared PDF Viewer
                if let doc = pdfDocument {
                    pdfSyncView(doc: doc, sessionId: id)
                } else if !isHost {
                    // Guest waiting for host to share PDF
                    HStack {
                        Image(systemName: "doc.viewfinder")
                            .foregroundColor(.secondary)
                        Text("Waiting for host to share a PDF…")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.cardBG)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                // Deep Link Share
                Button {
                    UIPasteboard.general.string = "myadhdapp://session/\(id)"
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                } label: {
                    HStack {
                        Image(systemName: "link")
                        Text("Copy Session Invite Link")
                            .fontWeight(.bold)
                    }
                    .font(.system(.body, design: .rounded))
                    .foregroundColor(Color(hex: "#34C759"))
                    .frame(maxWidth: .infinity)
                    .padding(14)
                    .background(Color(hex: "#34C759").opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(hex: "#34C759").opacity(0.4), lineWidth: 1.5))
                }
            }
            .padding(16)
        }
        .onAppear {
            if initialSessionId == nil { listenToSession(id) }
        }
    }

    // MARK: - Synced PDF Viewer
    @ViewBuilder
    private func pdfSyncView(doc: PDFDocument, sessionId id: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Shared PDF")
                    .font(.system(.callout, design: .rounded, weight: .bold))
                Spacer()
                Text("Page \(currentPage + 1) of \(doc.pageCount)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            PDFKitView(document: doc, currentPage: $currentPage)
                .frame(height: 380)
                .clipShape(RoundedRectangle(cornerRadius: 14))

            if isHost {
                HStack {
                    Button("< Prev") {
                        if currentPage > 0 {
                            currentPage -= 1
                            syncPage(currentPage, sessionId: id)
                        }
                    }
                    .disabled(currentPage == 0)
                    Spacer()
                    Button("Next >") {
                        if currentPage < doc.pageCount - 1 {
                            currentPage += 1
                            syncPage(currentPage, sessionId: id)
                        }
                    }
                    .disabled(currentPage >= doc.pageCount - 1)
                }
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundColor(.brand)
            }
        }
        .padding(16)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Logic
    private func startNewSession() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let newId = String(UUID().uuidString.prefix(6).uppercased())
        isHost = true
        sessionId = newId

        let data: [String: Any] = [
            "hostId": firebase.userId,
            "notes": "",
            "activeUsers": [firebase.userId],
            "currentPage": 0
        ]
        FirebaseManager.shared.db.collection("sessions").document(newId).setData(data)
        listenToSession(newId)
    }

    private func listenToSession(_ id: String) {
        FirebaseManager.shared.db.collection("sessions").document(id)
            .addSnapshotListener { snapshot, _ in
                guard let data = snapshot?.data() else { return }
                self.hostNotes   = data["notes"]       as? String   ?? ""
                self.activeUsers = data["activeUsers"] as? [String] ?? []

                let page = data["currentPage"] as? Int ?? 0
                if !self.isHost && page != self.currentPage {
                    self.currentPage = page
                }
            }
    }

    private func syncNotes(_ notes: String) {
        guard let id = sessionId, isHost else { return }
        FirebaseManager.shared.db.collection("sessions").document(id)
            .setData(["notes": notes], merge: true)
    }

    private func syncPage(_ page: Int, sessionId id: String) {
        FirebaseManager.shared.db.collection("sessions").document(id)
            .setData(["currentPage": page], merge: true)
    }

    private func loadPDF(_ url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        if let doc = PDFDocument(url: url) {
            pdfDocument = doc
            currentPage = 0
        }
    }
}

// MARK: - PDFKit SwiftUI Wrapper
struct PDFKitView: UIViewRepresentable {
    let document: PDFDocument
    @Binding var currentPage: Int

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = document
        pdfView.autoScales = true
        pdfView.displayMode = .singlePage
        pdfView.displayDirection = .horizontal
        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        if let page = document.page(at: currentPage) {
            pdfView.go(to: page)
        }
    }
}
