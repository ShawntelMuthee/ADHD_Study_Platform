//
//  ADHD_ProjectApp.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI
import FirebaseCore
import FirebaseAnalytics
import Combine
import SwiftData

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        FirebaseApp.configure()
        Analytics.setAnalyticsCollectionEnabled(true)
        return true
    }
}

struct SessionLink: Identifiable {
    let id: String
}

@MainActor
class AppRouter: ObservableObject {
    @Published var incomingSession: SessionLink? = nil
}

@main
struct ADHD_ProjectApp: App {
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var store = TaskStore()
    @StateObject private var firebase = FirebaseManager.shared
    @StateObject private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            Group {
                if firebase.currentUser == nil {
                    AuthView()
                        .environmentObject(firebase)
                } else {
                    ContentView()
                        .environmentObject(store)
                        .environmentObject(firebase)
                        .environmentObject(router)
                        .task {
                            store.setupListeners()
                        }
                        .onOpenURL { url in
                            if url.scheme == "myadhdapp" && url.host == "session" {
                                let sessionId = url.lastPathComponent
                                router.incomingSession = SessionLink(id: sessionId)
                                print("Deep Link received for session: \\(sessionId)")
                            }
                        }
                }
            }
            .onAppear {
                firebase.checkAuthState()
            }
        }
        .modelContainer(for: Flashcard.self)
    }
}
