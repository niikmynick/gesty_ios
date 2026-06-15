//
//  SplashView.swift
//  gesty
//
//  Created by Никита Кобик on 31.01.2026.
//

import SwiftUI
import SwiftData

struct SplashView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var appState = AppState()
    
    @State private var isAnimating = false
    @State private var showContent = false
    
    var body: some View {
        Group {
            if showContent {
                if appState.isOnboarded {
                    ContentView()
                        .environmentObject(appState)
                } else if !appState.isGameCenterAuthenticated && !appState.isGuestModeEnabled {
                    gameCenterRequiredView
                } else {
                    OnboardingView()
                        .environmentObject(appState)
                }
            } else {
                splashContent
            }
        }
        .onAppear {
            appState.initialize(with: modelContext)
            
            // Запускаем анимации
            withAnimation(.easeOut(duration: 0.8)) {
                isAnimating = true
            }
            
            // Переход после анимации
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeInOut(duration: 0.5)) {
                    showContent = true
                }
            }
        }
    }
    
    private var splashContent: some View {
        ZStack {
            // Градиентный фон
            LinearGradient(
                colors: [
                    GestyColors.success.opacity(0.1),
                    GestyColors.background
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: GestySpacing.lg) {
                Spacer()
                
                // Иконка
                ZStack {
                    Circle()
                        .fill(GestyColors.success.opacity(0.15))
                        .frame(width: 160, height: 160)
                        .scaleEffect(isAnimating ? 1.0 : 0.8)
                    
                    Image(systemName: "hand.raised.fingers.spread.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 80, height: 80)
                        .foregroundColor(GestyColors.success)
                        .rotationEffect(.degrees(isAnimating ? 0 : -10))
                }
                .animation(.spring(response: 0.8, dampingFraction: 0.6), value: isAnimating)
                
                Spacer()
                
                // Название
                VStack(spacing: GestySpacing.xs) {
                    Text("gesty")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .foregroundColor(GestyColors.textPrimary)
                    
                    Text("Изучай жестовый язык")
                        .font(GestyTypography.body)
                        .foregroundColor(GestyColors.textSecondary)
                }
                .opacity(isAnimating ? 1 : 0)
                .offset(y: isAnimating ? 0 : 20)
                .animation(.easeOut(duration: 0.6).delay(0.3), value: isAnimating)
                
                Spacer()
                Spacer()
            }
            .padding()
        }
    }

    private var gameCenterRequiredView: some View {
        VStack(spacing: GestySpacing.lg) {
            Spacer()

            ZStack {
                Circle()
                    .fill(GestyColors.success.opacity(0.15))
                    .frame(width: 110, height: 110)

                Image(systemName: "gamecontroller.fill")
                    .font(.system(size: 42))
                    .foregroundColor(GestyColors.success)
            }

            VStack(spacing: GestySpacing.xs) {
                Text("Подключаем Game Center")
                    .font(GestyTypography.title2)
                    .foregroundColor(GestyColors.textPrimary)

                Text("Это нужно для профиля и рейтинга. Если окно входа не появилось, попробуйте еще раз.")
                    .font(GestyTypography.body)
                    .foregroundColor(GestyColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, GestySpacing.lg)
            }

            if appState.isAuthenticatingGameCenter {
                VStack(spacing: GestySpacing.md) {
                    ProgressView()
                        .tint(GestyColors.success)
                    
                    Button("Продолжить без входа") {
                        appState.enableGuestMode()
                    }
                    .font(GestyTypography.caption)
                    .foregroundColor(GestyColors.textSecondary)
                }
            } else {
                VStack(spacing: GestySpacing.sm) {
                    GestyPrimaryButton("Войти в Game Center", icon: "gamecontroller.fill") {
                        appState.authenticateGameCenter()
                    }
                    
                    GestySecondaryButton("Продолжить без входа") {
                        appState.enableGuestMode()
                    }
                }
                .padding(.horizontal, GestySpacing.lg)
            }

            Spacer()
            Spacer()
        }
        .background(GestyColors.background.ignoresSafeArea())
    }
}

#Preview {
    SplashView()
        .modelContainer(for: [User.self, Unit.self, Lesson.self, LessonTask.self], inMemory: true)
}
