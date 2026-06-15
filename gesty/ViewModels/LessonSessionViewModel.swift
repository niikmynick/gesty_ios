//
//  LessonSessionViewModel.swift
//  gesty
//
//  ViewModel для прохождения урока
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class LessonSessionViewModel: ObservableObject {
    // Lesson data
    let lesson: Lesson
    let tasks: [LessonTask]
    private let lessonService: LessonService

    var lessonServicePublic: LessonService { lessonService }
    
    // State
    @Published var currentTaskIndex: Int = 0
    @Published var progress: LessonProgress?
    @Published var isCompleted: Bool = false
    @Published var earnedXP: Int = 0
    @Published var correctAnswers: Int = 0
    @Published var wrongAnswers: Int = 0
    
    // Task state
    @Published var selectedAnswer: String?
    @Published var isAnswerRevealed: Bool = false
    @Published var isCorrect: Bool?
    
    // Camera state
    @Published var predictedGesture: String = ""
    @Published var gestureConfirmed: Bool = false
    @Published var gestureHoldProgress: Double = 0
    
    // Hearts (lives)
    @Published var hearts: Int = 5
    
private var gestureHoldTimer: Timer?
    private let requiredHoldTime: TimeInterval = 0.8
    private var stabilizationGracePeriod: Int = 0
    private let maxGraceFrames = 5

    private var cachedGestureType: GestureType = .static
    private var cachedGestureLabel: String = ""
    private let gestureClassifierService = GestureClassifierService()

    var currentGestureType: GestureType {
        cachedGestureType
    }

    var currentGestureLabel: String {
        cachedGestureLabel
    }

    private func updateGestureCache() {
        print("[LessonSessionVM] updateGestureCache called, currentTaskIndex=\(currentTaskIndex)")
        guard let task = currentTask else {
            print("[LessonSessionVM] No current task, setting default .static")
            cachedGestureType = .static
            cachedGestureLabel = ""
            return
        }
        print("[LessonSessionVM] Task: gestureId=\(task.gestureId ?? "nil"), correctAnswer=\(task.correctAnswer)")
        if let gestureId = task.gestureId {
            let type = lessonService.gestureType(for: gestureId)
            print("[LessonSessionVM] Fetched gestureType=\(type) for gestureId=\(gestureId)")
            cachedGestureType = type
            cachedGestureLabel = gestureId
        } else {
            print("[LessonSessionVM] No gestureId, setting default .static")
            cachedGestureType = .static
            cachedGestureLabel = task.correctAnswer
        }
    }

    var currentTask: LessonTask? {
        guard currentTaskIndex < tasks.count else { return nil }
        return tasks[currentTaskIndex]
    }

    var totalTasks: Int {
        tasks.count
    }
    
    var progressValue: Double {
        if isCompleted { return 1.0 }
        guard totalTasks > 0 else { return 0 }
        return Double(currentTaskIndex) / Double(totalTasks)
    }
    
    var canContinue: Bool {
        if isAnswerRevealed { return true }
        if let task = currentTask {
            switch task.taskType {
            case .theory:
                return true
            case .gestureCamera:
                return gestureConfirmed
            case .gestureToMeaning, .meaningToGesture:
                return selectedAnswer != nil
            default:
                return selectedAnswer != nil
            }
        }
        return false
    }
    
    init(lesson: Lesson, lessonService: LessonService) {
        self.lesson = lesson
        self.tasks = lesson.tasks.sorted { $0.orderIndex < $1.orderIndex }
        self.lessonService = lessonService
        updateGestureCache()
    }
    
    // MARK: - Actions
    
    func selectAnswer(_ answer: String) {
        guard !isAnswerRevealed else { return }
        selectedAnswer = answer
    }
    
    func checkAnswer() {
        guard let task = currentTask, !isAnswerRevealed else { return }
        
        switch task.taskType {
        case .theory:
            isCorrect = true
            correctAnswers += 1
            earnedXP += task.xpReward
        case .gestureCamera:
            // Уже проверено через камеру
            if gestureConfirmed {
                isCorrect = true
                correctAnswers += 1
                earnedXP += task.xpReward
            } else {
                isCorrect = false
                wrongAnswers += 1
                hearts -= 1
            }
        case .gestureToMeaning, .meaningToGesture:
            let correct = selectedAnswer == task.correctAnswer
            isCorrect = correct
            if correct {
                correctAnswers += 1
                earnedXP += task.xpReward
            } else {
                wrongAnswers += 1
                hearts -= 1
            }
        default:
            let correct = selectedAnswer == task.correctAnswer
            isCorrect = correct
            if correct {
                correctAnswers += 1
                earnedXP += task.xpReward
            } else {
                wrongAnswers += 1
                hearts -= 1
            }
        }
        
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            isAnswerRevealed = true
        }
        
        // XP учитывается без всплывающего оверлея
    }
    
    func nextTask() {
        selectedAnswer = nil
        isAnswerRevealed = false
        isCorrect = nil
        gestureConfirmed = false
        gestureHoldProgress = 0
        predictedGesture = ""
        updateGestureCache()
        
        if currentTaskIndex + 1 < tasks.count {
            withAnimation(.easeInOut(duration: 0.3)) {
                currentTaskIndex += 1
            }
        } else {
            completeLesson()
        }
    }
    
    func completeLesson() {
        isCompleted = true
        // XP начисляется в AppState при закрытии экрана результатов
    }
    
    // MARK: - Camera Gesture Handling
    
    func updatePredictedGesture(_ gesture: String, gestureType: GestureType) {
        guard let task = currentTask,
              task.taskType == .gestureCamera,
              !gestureConfirmed else { return }
        
        predictedGesture = gesture
        
        switch gestureType {
        case .static:
            handleStaticGesture(gesture, task: task)
        case .dynamic:
            handleDynamicGesture(gesture, task: task)
        }
    }
    
    private func handleStaticGesture(_ gesture: String, task: LessonTask) {
        if normalizedCompare(gesture, task.correctAnswer) {
            stabilizationGracePeriod = maxGraceFrames
            if gestureHoldTimer == nil {
                startGestureHoldTimer()
            }
        } else {
            if stabilizationGracePeriod > 0 {
                stabilizationGracePeriod -= 1
            } else {
                resetGestureHoldTimer()
            }
        }
    }
    
    private func handleDynamicGesture(_ gesture: String, task: LessonTask) {
        if normalizedCompare(gesture, task.correctAnswer) {
            confirmGesture()
        }
    }
    
    private func normalizedCompare(_ s1: String, _ s2: String) -> Bool {
        let n1 = normalizeGestureLabel(s1)
        let n2 = normalizeGestureLabel(s2)
        return n1 == n2
    }
    
    private func normalizeGestureLabel(_ s: String) -> String {
        // Убираем пробелы, в нижний регистр
        let str = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        // Маппинг похожих символов латиницы на кириллицу
        let mapping: [Character: Character] = [
            "a": "а", "b": "б", "v": "в", "g": "г", "d": "д", "e": "е",
            "k": "к", "l": "л", "m": "м", "n": "н", "o": "о", "p": "п",
            "r": "р", "s": "с", "t": "т", "u": "у", "x": "х", "y": "у"
        ]
        
        var normalized = ""
        for char in str {
            if let mapped = mapping[char] {
                normalized.append(mapped)
            } else {
                normalized.append(char)
            }
        }
        return normalized
    }
    
    private func startGestureHoldTimer() {
        let startTime = Date()
        
        gestureHoldTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] timer in
            guard let self = self else {
                timer.invalidate()
                return
            }
            
            let elapsed = Date().timeIntervalSince(startTime)
            let progress = min(elapsed / self.requiredHoldTime, 1.0)
            
            DispatchQueue.main.async {
                self.gestureHoldProgress = progress
                
                if progress >= 1.0 {
                    self.confirmGesture()
                    timer.invalidate()
                    self.gestureHoldTimer = nil
                }
            }
        }
    }
    
    private func resetGestureHoldTimer() {
        gestureHoldTimer?.invalidate()
        gestureHoldTimer = nil
        
        withAnimation(.easeOut(duration: 0.2)) {
            gestureHoldProgress = 0
        }
    }
    
    private func confirmGesture() {
        withAnimation(.spring()) {
            gestureConfirmed = true
        }
        
        // Автоматически проверяем ответ
        checkAnswer()
    }
    
    // MARK: - Cleanup
    
    func cleanup() {
        gestureHoldTimer?.invalidate()
        gestureHoldTimer = nil
    }
}
