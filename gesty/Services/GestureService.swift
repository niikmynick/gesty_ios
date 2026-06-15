//
//  GestureService.swift
//  gesty
//
//  Сервис управления жестами
//

import Foundation
import SwiftData

@MainActor
final class GestureService {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadGestures()
    }

    func loadGestures() {
        let descriptor = FetchDescriptor<Gesture>(
            sortBy: [SortDescriptor(\.category, order: .forward)]
        )

        do {
            let gestures = try modelContext.fetch(descriptor)
            reseedGestures(existing: gestures)
        } catch {
            print("Failed to fetch gestures: \(error)")
            reseedGestures(existing: [])
        }
    }

    func getGestures(for category: String) -> [Gesture] {
        let descriptor = FetchDescriptor<Gesture>(
            predicate: #Predicate<Gesture> { $0.category == category },
            sortBy: [SortDescriptor(\.label, order: .forward)]
        )

        do {
            return try modelContext.fetch(descriptor)
        } catch {
            print("Failed to fetch gestures for category \(category): \(error)")
            return []
        }
    }

    func getGesture(by label: String) -> Gesture? {
        let descriptor = FetchDescriptor<Gesture>(
            predicate: #Predicate<Gesture> { $0.label == label }
        )

        do {
            return try modelContext.fetch(descriptor).first
        } catch {
            print("Failed to fetch gesture by label \(label): \(error)")
            return nil
        }
    }

    // MARK: - Seed Content

    private struct GestureSeed {
        let label: String
        let meaning: String
        let category: String
        let gestureType: GestureType
        let imageName: String?
        let videoURL: String?
        let gestureDescription: String?
    }

    private func reseedGestures(existing: [Gesture]) {
        let seeds = makeGestureSeeds()
        let existingByLabel = Dictionary(uniqueKeysWithValues: existing.map { ($0.label, $0) })
        var seenLabels = Set<String>()

        for seed in seeds {
            if let gesture = existingByLabel[seed.label] {
                gesture.meaning = seed.meaning
                gesture.category = seed.category
                gesture.gestureType = seed.gestureType
                gesture.imageName = seed.imageName
                gesture.videoURL = seed.videoURL
                gesture.gestureDescription = seed.gestureDescription
            } else {
                let gesture = Gesture(
                    label: seed.label,
                    meaning: seed.meaning,
                    category: seed.category,
                    gestureType: seed.gestureType,
                    imageName: seed.imageName,
                    videoURL: seed.videoURL,
                    gestureDescription: seed.gestureDescription
                )
                modelContext.insert(gesture)
            }
            seenLabels.insert(seed.label)
        }

        for gesture in existing where !seenLabels.contains(gesture.label) {
            modelContext.delete(gesture)
        }

        saveContext()
    }

    private func makeGestureSeeds() -> [GestureSeed] {
        var seeds: [GestureSeed] = []

        // MARK: - Letters
        let letterLabels: [(String, GestureType)] = [
            ("А", .static),
            ("Б", .static),
            ("В", .static),
            ("Г", .static),
            ("Д", .dynamic),
            ("Е", .static),
            ("Ё", .dynamic),
            ("Ж", .static),
            ("З", .dynamic),
            ("И", .static),
            ("Й", .dynamic),
            ("К", .dynamic),
            ("Л", .static),
            ("М", .static),
            ("Н", .static),
            ("О", .static),
            ("П", .static),
            ("Р", .static),
            ("С", .static),
            ("Т", .static),
            ("У", .static),
            ("Ф", .static),
            ("Х", .static),
            ("Ц", .dynamic),
            ("Ч", .static),
            ("Ш", .static),
            ("Щ", .dynamic),
            ("Ъ", .dynamic),
            ("Ы", .static),
            ("Ь", .dynamic),
            ("Э", .static),
            ("Ю", .static),
            ("Я", .static)
        ]
        for (label, type) in letterLabels {
            seeds.append(
                GestureSeed(
                    label: label,
                    meaning: "Буква \(label)",
                    category: "алфавит",
                    gestureType: type,
                    imageName: nil,
                    videoURL: nil,
                    gestureDescription: nil
                )
            )
        }

        // MARK: - Numbers (1-10)
        let numberLabels = ["Один", "Два", "Три", "Четыре", "Пять"]
        for label in numberLabels {
            seeds.append(
                GestureSeed(
                    label: label,
                    meaning: "Цифра \(label)",
                    category: "числа",
                    gestureType: .dynamic,
                    imageName: nil,
                    videoURL: nil,
                    gestureDescription: nil
                )
            )
        }

        // MARK: - Phrases
        let phrases: [(String, String, GestureType)] = [
            ("Привет", "Приветствие", .dynamic),
            ("Пока", "Прощание", .dynamic),
            ("Спасибо", "Благодарность", .dynamic),
            ("Вы", "Обращение", .static),
            ("Вода", "Предметы", .dynamic),
            ("Еда", "Предметы", .static)
        ]
        for (label, meaning, type) in phrases {
            seeds.append(
                GestureSeed(
                    label: label,
                    meaning: meaning,
                    category: "Слова",
                    gestureType: type,
                    imageName: nil,
                    videoURL: nil,
                    gestureDescription: nil
                )
            )
        }

        return seeds
    }

    func seedInitialGestures() {
        print("[GestureService] Seeding initial gestures...")
        reseedGestures(existing: [])
    }

    // MARK: - Private

    private func saveContext() {
        do {
            try modelContext.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
}
