//
//  FocusGardenView.swift
//  ADHD_Project
//
//  Focus Garden: A digital plant that grows with completed Pomodoro sessions.
//  Streak Shield logic + Timer Skin Shop.
//

import SwiftUI
import Combine

// MARK: - Garden Store (Persistence)
final class GardenStore: ObservableObject {
    @Published var sessionsCompleted: Int {
        didSet { UserDefaults.standard.set(sessionsCompleted, forKey: "garden_sessions") }
    }
    @Published var coins: Int {
        didSet { UserDefaults.standard.set(coins, forKey: "garden_coins") }
    }
    @Published var streakShields: Int {
        didSet { UserDefaults.standard.set(streakShields, forKey: "garden_shields") }
    }
    @Published var streak: Int {
        didSet { UserDefaults.standard.set(streak, forKey: "garden_streak") }
    }
    @Published var lastSessionDate: Date? {
        didSet {
            if let d = lastSessionDate { UserDefaults.standard.set(d, forKey: "garden_lastDate") }
        }
    }
    @Published var ownedSkins: Set<String> {
        didSet { UserDefaults.standard.set(Array(ownedSkins), forKey: "garden_skins") }
    }
    @Published var activeSkin: String {
        didSet { UserDefaults.standard.set(activeSkin, forKey: "garden_activeSkin") }
    }

    init() {
        sessionsCompleted = UserDefaults.standard.integer(forKey: "garden_sessions")
        coins           = UserDefaults.standard.integer(forKey: "garden_coins")
        streakShields   = UserDefaults.standard.integer(forKey: "garden_shields")
        streak          = UserDefaults.standard.integer(forKey: "garden_streak")
        lastSessionDate = UserDefaults.standard.object(forKey: "garden_lastDate") as? Date
        let skins       = UserDefaults.standard.stringArray(forKey: "garden_skins") ?? ["classic"]
        ownedSkins      = Set(skins)
        activeSkin      = UserDefaults.standard.string(forKey: "garden_activeSkin") ?? "classic"
    }

    // Call this after every completed Pomodoro session
    func recordSession() {
        let cal = Calendar.current
        let now = Date()

        // Streak logic
        if let last = lastSessionDate {
            if cal.isDateInYesterday(last) {
                streak += 1
            } else if !cal.isDateInToday(last) {
                // Streak broken — shield saves it
                if streakShields > 0 {
                    streakShields -= 1
                } else {
                    streak = 1
                }
            }
        } else {
            streak = 1
        }

        // Award shield every 7-day streak
        if streak % 7 == 0 { streakShields += 1 }

        lastSessionDate = now
        sessionsCompleted += 1
        coins += 10 // 10 coins per session
    }

    var plantLevel: Int {
        switch sessionsCompleted {
        case 0..<3:   return 0  // Seed
        case 3..<7:   return 1  // Sprout
        case 7..<15:  return 2  // Sapling
        case 15..<30: return 3  // Bush
        default:      return 4  // Tree
        }
    }

    var plantEmoji: String {
        ["🌰", "🌱", "🌿", "🪴", "🌳"][plantLevel]
    }
    var plantImage: String? {
        ["plant_stage_0", "plant_stage_1", "plant_stage_2", "plant_stage_3", "plant_stage_4"][plantLevel]
    }
    var plantLabel: String {
        ["Seed", "Sprout", "Sapling", "Garden Bush", "Ancient Tree"][plantLevel]
    }
    var nextLevelSessions: Int {
        [3, 7, 15, 30, 999][plantLevel]
    }
    var plantProgress: Double {
        let thresholds = [0, 3, 7, 15, 30]
        let current = thresholds[min(plantLevel, thresholds.count - 1)]
        let next    = nextLevelSessions
        let range   = Double(next - current)
        guard range > 0 else { return 1.0 }
        return Double(sessionsCompleted - current) / range
    }
}

// MARK: - Timer Skin Model
struct TimerSkin: Identifiable {
    let id: String
    let name: String
    let emoji: String
    let imageName: String?
    let color: Color
    let price: Int
}

let allSkins: [TimerSkin] = [
    TimerSkin(id: "classic", name: "Classic Tomato",  emoji: "🍅", imageName: "skin_classic", color: Color(hex: "#FF3B30"), price: 0),
    TimerSkin(id: "gold",    name: "Gold Tomato",     emoji: "🏅", imageName: "skin_gold",    color: Color(hex: "#FFD60A"), price: 50),
    TimerSkin(id: "green",   name: "Zen Garden",      emoji: "🍃", imageName: "skin_green",   color: Color(hex: "#34C759"), price: 80),
    TimerSkin(id: "cyber",   name: "Cyberpunk Neon",  emoji: "⚡", imageName: "skin_cyber",   color: Color(hex: "#BF5AF2"), price: 120),
    TimerSkin(id: "ice",     name: "Ice Focus",       emoji: "❄️", imageName: "skin_ice",     color: Color(hex: "#64D2FF"), price: 150),
]

// MARK: - FocusGardenView
struct FocusGardenView: View {
    @StateObject private var garden = GardenStore()
    @State private var showShop = false
    @State private var showCelebration = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    gardenCard
                    streakCard
                    quickStatsCard
                    shopPreviewCard
                }
                .padding(16)
            }
            .background(Color.pageBG.ignoresSafeArea())
            .navigationTitle("Focus Garden")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showShop = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "bag.fill")
                            Text("\(garden.coins)")
                                .font(.system(.callout, design: .rounded, weight: .bold))
                        }
                        .foregroundColor(.brand)
                    }
                }
            }
            .sheet(isPresented: $showShop) {
                NavigationStack {
                    AwardsShopView()
                        .environmentObject(garden)
                }
            }
            // DEV BUTTON – remove before shipping
            .safeAreaInset(edge: .bottom) {
                Button("+ Simulate Session") {
                    garden.recordSession()
                    withAnimation(.spring()) { showCelebration = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        withAnimation { showCelebration = false }
                    }
                }
                .font(.system(.callout, design: .rounded, weight: .semibold))
                .foregroundColor(.white)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(Color.brand)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .shadow(color: Color.brand.opacity(0.35), radius: 8, x: 0, y: 4)
            }
        }
    }

    // MARK: - Garden Card
    private var gardenCard: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.brandGreen.opacity(0.08))
                    .frame(width: 140, height: 140)

                if let img = garden.plantImage, UIImage(named: img) != nil {
                    Image(img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 100, height: 100)
                        .scaleEffect(showCelebration ? 1.2 : 1.0)
                } else {
                    Text(garden.plantEmoji)
                        .font(.system(size: 80))
                        .scaleEffect(showCelebration ? 1.3 : 1.0)
                }
            }

            Text(garden.plantLabel)
                .font(.system(.title3, design: .rounded, weight: .black))

            Text("\(garden.sessionsCompleted) sessions completed")
                .font(.system(.subheadline, design: .rounded))
                .foregroundColor(.secondary)

            if garden.plantLevel < 4 {
                VStack(spacing: 6) {
                    HStack {
                        Text("Growth")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("\(garden.nextLevelSessions - garden.sessionsCompleted) sessions to next level")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 5).fill(Color.secondary.opacity(0.12)).frame(height: 8)
                            RoundedRectangle(cornerRadius: 5)
                                .fill(LinearGradient(colors: [Color.brandGreen, Color(hex: "#00C851")], startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * max(0.02, garden.plantProgress), height: 8)
                                .animation(.spring(), value: garden.plantProgress)
                        }
                    }.frame(height: 8)
                }
            } else {
                Text("🌟 Max Level! You are the Ancient Tree!")
                    .font(.caption.bold())
                    .foregroundColor(.brandGreen)
            }
        }
        .padding(20)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
    }

    // MARK: - Streak Card
    private var streakCard: some View {
        HStack(spacing: 0) {
            VStack(spacing: 6) {
                Text("\(garden.streak)")
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .foregroundColor(.brand)
                Text("Day Streak 🔥")
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)

            Divider().frame(height: 60)

            VStack(spacing: 6) {
                Text("\(garden.streakShields)")
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: "#007AFF"))
                Text("Shields 🛡️")
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(20)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
    }

    // MARK: - Quick Stats
    private var quickStatsCard: some View {
        HStack(spacing: 0) {
            statCell(label: "Coins", value: "\(garden.coins)", icon: "dollarsign.circle.fill", color: Color(hex: "#FFD60A"))
            Divider().frame(height: 50)
            let activeSkin = allSkins.first(where: { $0.id == garden.activeSkin })
            if let img = activeSkin?.imageName, UIImage(named: img) != nil {
                statCell(label: "Skin", value: "", icon: nil, customImage: img, color: .brand)
            } else {
                statCell(label: "Skin", value: activeSkin?.emoji ?? "🍅", icon: nil, color: .brand)
            }
            Divider().frame(height: 50)
            statCell(label: "Owned", value: "\(garden.ownedSkins.count)", icon: "bag.fill", color: Color(hex: "#AF52DE"))
        }
        .padding(16)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
    }

    private func statCell(label: String, value: String, icon: String?, customImage: String? = nil, color: Color) -> some View {
        VStack(spacing: 4) {
            if let customImage = customImage {
                Image(customImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 24, height: 24)
            } else if let icon = icon {
                Image(systemName: icon).foregroundColor(color)
            }
            if !value.isEmpty {
                Text(value)
                    .font(.system(.title2, design: .rounded, weight: .black))
                    .foregroundColor(color)
            }
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Shop Preview
    private var shopPreviewCard: some View {
        Button { showShop = true } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("🛒 Awards Shop")
                        .font(.system(.headline, design: .rounded, weight: .black))
                    Text("Spend your coins on Tomato Timer skins")
                        .font(.system(.caption, design: .rounded))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding(18)
            .background(Color.cardBG)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Awards Shop View
struct AwardsShopView: View {
    @EnvironmentObject var garden: GardenStore
    @State private var purchasedSkin: String? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Coin Balance
                HStack {
                    Image(systemName: "dollarsign.circle.fill")
                        .foregroundColor(Color(hex: "#FFD60A"))
                    Text("\(garden.coins) coins")
                        .font(.system(.headline, design: .rounded, weight: .black))
                    Spacer()
                }
                .padding(14)
                .background(Color.cardBG)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                ForEach(allSkins) { skin in
                    skinRow(skin)
                }
            }
            .padding(16)
        }
        .background(Color.pageBG.ignoresSafeArea())
        .navigationTitle("Timer Skins Shop")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func skinRow(_ skin: TimerSkin) -> some View {
        let owned    = garden.ownedSkins.contains(skin.id)
        let isActive = garden.activeSkin == skin.id
        let canAfford = garden.coins >= skin.price

        return HStack(spacing: 14) {
            if let img = skin.imageName, UIImage(named: img) != nil {
                Image(img)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 40, height: 40)
                    .padding(7)
                    .background(skin.color.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                Text(skin.emoji)
                    .font(.system(size: 40))
                    .frame(width: 55, height: 55)
                    .background(skin.color.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(skin.name)
                    .font(.system(.headline, design: .rounded, weight: .bold))
                if skin.price == 0 {
                    Text("Free — default")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text("\(skin.price) coins")
                        .font(.caption.bold())
                        .foregroundColor(skin.color)
                }
            }

            Spacer()

            if isActive {
                Text("Active")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(skin.color.opacity(0.2))
                    .foregroundColor(skin.color)
                    .clipShape(Capsule())
            } else if owned {
                Button("Equip") {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    garden.activeSkin = skin.id
                }
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.brandBlue.opacity(0.15))
                .foregroundColor(.brandBlue)
                .clipShape(Capsule())
            } else {
                Button("Buy") {
                    guard canAfford else { return }
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    garden.coins -= skin.price
                    garden.ownedSkins.insert(skin.id)
                    garden.activeSkin = skin.id
                }
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(canAfford ? skin.color : Color.gray)
                .foregroundColor(.white)
                .clipShape(Capsule())
                .disabled(!canAfford)
            }
        }
        .padding(14)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.04), radius: 5, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(isActive ? skin.color.opacity(0.5) : Color.clear, lineWidth: 2)
        )
    }
}
