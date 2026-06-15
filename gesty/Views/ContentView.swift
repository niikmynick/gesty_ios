//
//  ContentView.swift
//  gesty
//
//  Created by Никита Кобик on 21.01.2026.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            MainView()
                .tabItem {
                    Label("Главная", systemImage: selectedTab == 0 ? "house.fill" : "house")
                }
                .tag(0)
            
            LessonsView()
                .tabItem {
                    Label("Обучение", systemImage: selectedTab == 1 ? "book.fill" : "book")
                }
                .tag(1)

            StatsView()
                .tabItem {
                    Label("Статистика", systemImage: selectedTab == 2 ? "chart.bar.fill" : "chart.bar")
                }
                .tag(2)
            
            ProfileView()
                .tabItem {
                    Label("Настройки", systemImage: selectedTab == 3 ? "gearshape.fill" : "gearshape")
                }
                .tag(3)
        }
        .tint(GestyColors.success)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
