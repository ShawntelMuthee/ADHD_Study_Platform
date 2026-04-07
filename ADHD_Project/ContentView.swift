//
//  ContentView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI
import Combine

struct ContentView: View {
    @EnvironmentObject var store: TaskStore
    @EnvironmentObject var firebase: FirebaseManager
    @EnvironmentObject var router: AppRouter
    @State private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {

            TodayView()
                .tabItem {
                    Label("Today", systemImage: "house.fill")
                }
                .tag(0)

            HistoryHubView()
                .tabItem {
                    Label("History", systemImage: "clock.fill")
                }
                .tag(1)

            LibraryView()
                .tabItem {
                    Label("Library", systemImage: "book.fill")
                }
                .tag(2)

            AwardsView()
                .tabItem {
                    Label("Awards", systemImage: "trophy.fill")
                }
                .tag(3)

            FocusGardenView()
                .tabItem {
                    Label("Garden", systemImage: "leaf.fill")
                }
                .tag(4)
        }
        .tint(Color.brand)
        .sheet(item: $router.incomingSession) { sessionLink in
            NavigationStack {
                CollaborativeSessionView(initialSessionId: sessionLink.id)
                    .environmentObject(firebase)
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(TaskStore())
        .environmentObject(FirebaseManager.shared)
        .environmentObject(AppRouter())
}
