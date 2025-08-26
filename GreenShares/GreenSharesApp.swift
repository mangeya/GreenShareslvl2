//
//  GreenSharesApp.swift
//  GreenShares
//
//  Created by Mark Le on 2/11/25.
//

import SwiftUI
import SwiftData

@main
struct GreenSharesApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [
            User.self,
            CarbonProject.self,
            CarbonHolding.self,
            Transaction.self,
            FootprintEntry.self,
            IdentityVerification.self,
            APIConnection.self
        ])
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var users: [User]
    @State private var currentUser: User?
    @State private var isLoggedIn = false
    @State private var showingSplash = true
    
    var body: some View {
        Group {
            if showingSplash {
                SplashView(isLoggedIn: $isLoggedIn)
                    .onAppear {
                        initializeApp()
                    }
            } else if isLoggedIn, let user = currentUser {
                MainTabView(user: user)
            } else {
                OnboardingView(isLoggedIn: $isLoggedIn, onUserLogin: handleUserLogin)
            }
        }
        .onChange(of: isLoggedIn) { _, newValue in
            if newValue && currentUser == nil {
                loadOrCreateUser()
            }
            showingSplash = false
        }
    }
    
    private func initializeApp() {
        if users.isEmpty {
            seedDemoData()
        }
        
        if let savedUserEmail = UserDefaults.standard.string(forKey: "logged_in_user_email"),
           let user = users.first(where: { $0.email == savedUserEmail }) {
            currentUser = user
            isLoggedIn = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showingSplash = false
        }
    }
    
    private func handleUserLogin(email: String) {
        if let user = users.first(where: { $0.email == email }) {
            currentUser = user
        } else {
            let newUser = User(email: email)
            modelContext.insert(newUser)
            try? modelContext.save()
            currentUser = newUser
        }
        
        UserDefaults.standard.set(email, forKey: "logged_in_user_email")
        isLoggedIn = true
    }
    
    private func loadOrCreateUser() {
        if let savedEmail = UserDefaults.standard.string(forKey: "logged_in_user_email"),
           let user = users.first(where: { $0.email == savedEmail }) {
            currentUser = user
        }
    }
    
    private func seedDemoData() {
        let projects = [
            CarbonProject(
                name: "Amazon Rainforest Protection",
                description: "Preserves critical rainforest ecosystems and biodiversity",
                pricePerTon: 12.00,
                imageName: "Trees",
                location: "Brazil",
                projectType: .reforestation
            ),
            CarbonProject(
                name: "Solar Farm Initiative",
                description: "Powers communities with clean solar energy",
                pricePerTon: 15.50,
                imageName: "PlantGrowing",
                location: "Nevada, USA",
                projectType: .solarEnergy
            ),
            CarbonProject(
                name: "Wind Energy Development",
                description: "Offshore wind turbines generating clean electricity",
                pricePerTon: 11.25,
                imageName: "MoneyPlant",
                location: "Scotland, UK",
                projectType: .windEnergy
            )
        ]
        
        for project in projects {
            modelContext.insert(project)
        }
        
        try? modelContext.save()
    }
}

struct MainTabView: View {
    let user: User
    
    var body: some View {
        TabView {
            TrackView(user: user)
                .tabItem {
                    Image(systemName: "chart.pie.fill")
                    Text("Track")
                }
            InvestView(user: user)
                .tabItem {
                    Image(systemName: "leaf.arrow.circlepath")
                    Text("Invest")
                }
            TradeView(user: user)
                .tabItem {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                    Text("Trade")
                }
            RewardView(user: user)
                .tabItem {
                    Image(systemName: "star.fill")
                    Text("Reward")
                }
            RetireView(user: user)
                .tabItem {
                    Image(systemName: "leaf.fill")
                    Text("Retire")
                }
        }
        .environmentObject(PortfolioManager(user: user))
    }
}
