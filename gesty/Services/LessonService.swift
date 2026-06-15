//
//  LessonService.swift
//  gesty
//
//  Сервис управления уроками и контентом
//

import Foundation
import SwiftData
import Combine

@MainActor
final class LessonService: ObservableObject {
    private let modelContext: ModelContext

    @Published var units: [Unit] = []
    @Published var currentUnit: Unit?
    @Published var currentLesson: Lesson?

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadUnits()
    }

    // MARK: - Loading

    func loadUnits() {
        let descriptor = FetchDescriptor<Unit>(
            sortBy: [SortDescriptor(\.orderIndex, order: .forward)]
        )

        do {
            let existing = try modelContext.fetch(descriptor)
            if existing.isEmpty {
                seedInitialContent()
            }
            units = try modelContext.fetch(descriptor)
        } catch {
            print("Failed to fetch units: \(error)")
        }
    }

    func getLessons(for unit: Unit) -> [Lesson] {
        unit.lessons.sorted { $0.orderIndex < $1.orderIndex }
    }

    func getTasks(for lesson: Lesson) -> [LessonTask] {
        lesson.tasks.sorted { $0.orderIndex < $1.orderIndex }
    }

    func gestureType(for gestureId: String) -> GestureType {
        let descriptor = FetchDescriptor<Gesture>(
            sortBy: [SortDescriptor(\.label, order: .forward)]
        )

        do {
            let gestures = try modelContext.fetch(descriptor)
            if let gesture = gestures.first(where: { $0.label == gestureId }) {
                return gesture.gestureType
            }
            return .static
        } catch {
            return .static
        }
    }

    func lessonRewardXP(for lesson: Lesson) -> Int {
        let fullLessonXP = lesson.tasks.reduce(0) { $0 + $1.xpReward }
        guard fullLessonXP > 0 else { return 0 }

        let reducedXP = fullLessonXP / 3
        return normalizeToNearestFive(reducedXP)
    }

    // MARK: - Progress

    func getProgress(for lesson: Lesson, userId: UUID) -> LessonProgress? {
        let lessonId = lesson.id
        let descriptor = FetchDescriptor<LessonProgress>()

        do {
            let allProgress = try modelContext.fetch(descriptor)
            return allProgress.first { $0.lessonId == lessonId && $0.userId == userId }
        } catch {
            print("Failed to fetch lesson progress: \(error)")
            return nil
        }
    }

    @discardableResult
    func recordLessonResult(
        lesson: Lesson,
        userId: UUID,
        correctAnswers: Int,
        totalTasks: Int
    ) -> Bool {
        let progress = startLesson(lesson, userId: userId)
        progress.attemptsCount += 1

        let safeCorrect = max(0, correctAnswers)
        let safeTotal = max(0, totalTasks)
        let newAccuracy = safeTotal > 0 ? Double(safeCorrect) / Double(safeTotal) : 0

        if progress.isFormallyCompleted {
            if newAccuracy > 0.6 && newAccuracy > progress.accuracy {
                progress.complete(correctAnswers: safeCorrect, totalTasks: safeTotal)
            }
            saveContext()
            return true
        }

        progress.correctAnswers = safeCorrect
        progress.totalTasks = safeTotal

        if newAccuracy >= 0.6 {
            progress.completedAt = Date()
            saveContext()
            return true
        }

        progress.completedAt = nil
        saveContext()
        return false
    }

    func startLesson(_ lesson: Lesson, userId: UUID) -> LessonProgress {
        if let existingProgress = getProgress(for: lesson, userId: userId) {
            return existingProgress
        }

        let progress = LessonProgress(lessonId: lesson.id, userId: userId)
        modelContext.insert(progress)
        saveContext()
        return progress
    }

    func completeTask(_ task: LessonTask, progress: LessonProgress) {
        progress.completeTask(task.id, xp: task.xpReward)
        progress.attemptsCount += 1
        saveContext()
    }

    func finishLesson(_ progress: LessonProgress) {
        progress.complete()
        saveContext()
    }

    func resetProgress(for userId: UUID) {
        let descriptor = FetchDescriptor<LessonProgress>()

        do {
            let allProgress = try modelContext.fetch(descriptor)
            allProgress
                .filter { $0.userId == userId }
                .forEach { modelContext.delete($0) }
        } catch {
            print("Failed to reset lesson progress: \(error)")
        }

        for index in units.indices {
            units[index].isUnlocked = (index == 0)
        }

        currentUnit = units.first
        currentLesson = units.first.flatMap { getLessons(for: $0).first }
        saveContext()
    }

    // MARK: - Unlock Logic

    func checkAndUnlockNextContent(userId: UUID) {
        // Простая логика: разблокируем следующий урок/юнит после завершения предыдущего
        for (unitIndex, unit) in units.enumerated() {
            let lessons = getLessons(for: unit)
            var allLessonsCompleted = true

            for lesson in lessons {
                if let progress = getProgress(for: lesson, userId: userId), progress.isFormallyCompleted {
                    continue
                }
                allLessonsCompleted = false
                break
            }

            // Если все уроки юнита завершены, разблокируем следующий юнит
            if allLessonsCompleted && unitIndex + 1 < units.count {
                units[unitIndex + 1].isUnlocked = true
            }
        }

        saveContext()
    }

    // MARK: - Seed Content

    private struct LessonTaskSeed {
        let taskType: TaskType
        let orderIndex: Int
        let xpReward: Int
        let promptText: String
        let correctAnswer: String
        let options: [String]
        let gestureId: String?
        let gestureImageName: String?
        let gestureVideoURL: String?
        let theoryContent: String?
    }

    private func upsertUnit(
        existingUnits: inout [Unit],
        title: String,
        subtitle: String,
        icon: String,
        orderIndex: Int,
        defaultUnlocked: Bool
    ) -> Unit {
        if let unit = existingUnits.first(where: { $0.orderIndex == orderIndex }) {
            unit.title = title
            unit.subtitle = subtitle
            unit.icon = icon
            if defaultUnlocked {
                unit.isUnlocked = unit.isUnlocked || defaultUnlocked
            }
            return unit
        }

        let unit = Unit(
            title: title,
            subtitle: subtitle,
            icon: icon,
            orderIndex: orderIndex,
            isUnlocked: defaultUnlocked
        )
        modelContext.insert(unit)
        existingUnits.append(unit)
        return unit
    }

    private func upsertLesson(
        in unit: Unit,
        title: String,
        subtitle: String,
        orderIndex: Int,
        xpReward: Int,
        estimatedMinutes: Int,
        tasks: [LessonTaskSeed]
    ) {
        let lesson: Lesson
        if let existingLesson = unit.lessons.first(where: { $0.orderIndex == orderIndex }) {
            lesson = existingLesson
        } else {
            let newLesson = Lesson(
                title: title,
                subtitle: subtitle,
                orderIndex: orderIndex,
                xpReward: xpReward,
                estimatedMinutes: estimatedMinutes
            )
            unit.lessons.append(newLesson)
            lesson = newLesson
        }

        lesson.title = title
        lesson.subtitle = subtitle
        lesson.orderIndex = orderIndex
        lesson.xpReward = xpReward
        lesson.estimatedMinutes = estimatedMinutes

        applyTasks(tasks, to: lesson)
    }

    private func applyTasks(_ seeds: [LessonTaskSeed], to lesson: Lesson) {
        let existingByOrder = Dictionary(uniqueKeysWithValues: lesson.tasks.map { ($0.orderIndex, $0) })
        let seedOrders = Set(seeds.map { $0.orderIndex })
        var updatedTasks: [LessonTask] = []

        for seed in seeds {
            if let task = existingByOrder[seed.orderIndex] {
                task.taskType = seed.taskType
                task.orderIndex = seed.orderIndex
                task.xpReward = seed.xpReward
                task.promptText = seed.promptText
                task.correctAnswer = seed.correctAnswer
                task.options = seed.options
                task.gestureId = seed.gestureId
                task.gestureImageName = seed.gestureImageName
                task.gestureVideoURL = seed.gestureVideoURL
                task.theoryContent = seed.theoryContent
                updatedTasks.append(task)
            } else {
                let task = LessonTask(
                    taskType: seed.taskType,
                    orderIndex: seed.orderIndex,
                    xpReward: seed.xpReward,
                    promptText: seed.promptText,
                    correctAnswer: seed.correctAnswer,
                    options: seed.options,
                    gestureId: seed.gestureId,
                    gestureImageName: seed.gestureImageName,
                    gestureVideoURL: seed.gestureVideoURL,
                    theoryContent: seed.theoryContent
                )
                updatedTasks.append(task)
            }
        }

        for task in lesson.tasks where !seedOrders.contains(task.orderIndex) {
            modelContext.delete(task)
        }

        lesson.tasks = updatedTasks
    }

    func seedInitialContent() {

        // MARK: - Unit 1: Алфавит I

        let unit1 = Unit(
            title: "Алфавит I",
            subtitle: "Основы дактилологии",
            icon: "textformat.abc",
            orderIndex: 0,
            isUnlocked: true
        )

        // MARK: Lesson 1.1

        let lesson1_1 = Lesson(
            title: "Буквы А-Б",
            subtitle: "Первые буквы",
            orderIndex: 0,
            xpReward: 45,
            estimatedMinutes: 8
        )

        lesson1_1.tasks = [

            LessonTask(
                taskType: .theory,
                orderIndex: 0,
                xpReward: 5,
                promptText: "Что такое дактилология?",
                correctAnswer: "",
                theoryContent:
    """
    В русском жестовом языке каждая буква имеет собственную форму руки.

    Это называется дактилологией.

    Сегодня изучим:
    • А
    • Б
    """
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 1,
                xpReward: 5,
                promptText: "Буква А",
                correctAnswer: "",
                theoryContent:
    """
    Буква «А» — сжатый кулак.

    Большой палец находится сбоку ладони.

    ![а]
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 2,
                xpReward: 10,
                promptText: "Покажите букву «А»",
                correctAnswer: "А",
                gestureId: "А"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 3,
                xpReward: 5,
                promptText: "Какая это буква?",
                correctAnswer: "А",
                options: ["А", "Б", "В", "Г"],
                gestureId: "А"
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 4,
                xpReward: 5,
                promptText: "Буква Б",
                correctAnswer: "",
                theoryContent:
    """
    Буква «Б» показывается прямыми пальцами вверх.

    Большой палец прижат к ладони.

    ![б]
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 5,
                xpReward: 10,
                promptText: "Покажите букву «Б»",
                correctAnswer: "Б",
                gestureId: "Б"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 6,
                xpReward: 5,
                promptText: "Какая это буква?",
                correctAnswer: "Б",
                options: ["А", "Б", "В", "Г"],
                gestureId: "Б"
            ),

            LessonTask(
                taskType: .meaningToGesture,
                orderIndex: 7,
                xpReward: 5,
                promptText: "Выберите букву «А»",
                correctAnswer: "А",
                options: ["А", "Б", "В", "Г"]
            )
        ]

        unit1.lessons.append(lesson1_1)

        // MARK: Lesson 1.2

        let lesson1_2 = Lesson(
            title: "Буквы В-Г",
            subtitle: "Новые буквы",
            orderIndex: 1,
            xpReward: 50,
            estimatedMinutes: 9
        )

        lesson1_2.tasks = [

            LessonTask(
                taskType: .theory,
                orderIndex: 0,
                xpReward: 5,
                promptText: "Повторение",
                correctAnswer: "",
                theoryContent:
    """
    Перед изучением новых букв повторим:
    • А
    • Б
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 1,
                xpReward: 10,
                promptText: "Покажите букву «А»",
                correctAnswer: "А",
                gestureId: "А"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 2,
                xpReward: 5,
                promptText: "Какая это буква?",
                correctAnswer: "Б",
                options: ["А", "Б", "В", "Г"],
                gestureId: "Б"
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 3,
                xpReward: 5,
                promptText: "Буква В",
                correctAnswer: "",
                theoryContent:
    """
    Буква «В» — раскрытая ладонь.

    Пальцы направлены вверх.

    ![в]
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 4,
                xpReward: 10,
                promptText: "Покажите букву «В»",
                correctAnswer: "В",
                gestureId: "В"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 5,
                xpReward: 5,
                promptText: "Какая это буква?",
                correctAnswer: "В",
                options: ["А", "Б", "В", "Г"],
                gestureId: "В"
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 6,
                xpReward: 5,
                promptText: "Буква Г",
                correctAnswer: "",
                theoryContent:
    """
    Буква «Г» — вытянут указательный палец.

    Остальные пальцы согнуты.

    ![г]
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 7,
                xpReward: 10,
                promptText: "Покажите букву «Г»",
                correctAnswer: "Г",
                gestureId: "Г"
            ),

            LessonTask(
                taskType: .fillBlank,
                orderIndex: 8,
                xpReward: 5,
                promptText: "А, Б, _, Г",
                correctAnswer: "В",
                options: ["В", "Д", "Е", "Ж"]
            )
        ]

        unit1.lessons.append(lesson1_2)

        // MARK: Lesson 1.3

        let lesson1_3 = Lesson(
            title: "Буквы Д-Е",
            subtitle: "Динамические жесты",
            orderIndex: 2,
            xpReward: 55,
            estimatedMinutes: 10
        )

        lesson1_3.tasks = [

            LessonTask(
                taskType: .theory,
                orderIndex: 0,
                xpReward: 5,
                promptText: "Динамические буквы",
                correctAnswer: "",
                theoryContent:
    """
    Некоторые буквы в РЖЯ требуют движения рукой.

    Сегодня:
    • Д
    • Е
    """
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 1,
                xpReward: 5,
                promptText: "Буква Д",
                correctAnswer: "",
                theoryContent:
    """
    Буква «Д» выполняется движением руки.

    Сначала внимательно посмотрите анимацию.
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 2,
                xpReward: 10,
                promptText: "Покажите букву «Д»",
                correctAnswer: "Д",
                gestureId: "Д"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 3,
                xpReward: 5,
                promptText: "Какая это буква?",
                correctAnswer: "Д",
                options: ["Г", "Д", "Е", "Ж"],
                gestureId: "Д"
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 4,
                xpReward: 5,
                promptText: "Буква Е",
                correctAnswer: "",
                theoryContent:
    """
    Буква «Е» — статический жест.

    Следите за формой пальцев.
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 5,
                xpReward: 10,
                promptText: "Покажите букву «Е»",
                correctAnswer: "Е",
                gestureId: "Е"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 6,
                xpReward: 5,
                promptText: "Какая это буква?",
                correctAnswer: "Е",
                options: ["Д", "Е", "Ж", "З"],
                gestureId: "Е"
            ),

            // Интервальное повторение
            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 7,
                xpReward: 10,
                promptText: "Покажите букву «А»",
                correctAnswer: "А",
                gestureId: "А"
            ),

            LessonTask(
                taskType: .meaningToGesture,
                orderIndex: 8,
                xpReward: 5,
                promptText: "Выберите букву «В»",
                correctAnswer: "В",
                options: ["А", "Б", "В", "Г"]
            )
        ]

        unit1.lessons.append(lesson1_3)

        modelContext.insert(unit1)

        // MARK: - Unit 2: Числа

        let unit2 = Unit(
            title: "Числа",
            subtitle: "Счет на пальцах",
            icon: "123.rectangle",
            orderIndex: 1,
            isUnlocked: false
        )

        // MARK: Lesson 2.1

        let lesson2_1 = Lesson(
            title: "Числа 1-2",
            subtitle: "Начинаем считать",
            orderIndex: 0,
            xpReward: 45,
            estimatedMinutes: 8
        )

        lesson2_1.tasks = [

            LessonTask(
                taskType: .theory,
                orderIndex: 0,
                xpReward: 5,
                promptText: "Числа в РЖЯ",
                correctAnswer: "",
                theoryContent:
    """
    Числа в РЖЯ часто показываются количеством пальцев.

    Сегодня:
    • Один
    • Два
    """
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 1,
                xpReward: 5,
                promptText: "Число Один",
                correctAnswer: "",
                theoryContent:
    """
    Число «Один» — поднятый указательный палец.
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 2,
                xpReward: 10,
                promptText: "Покажите число «Один»",
                correctAnswer: "Один",
                gestureId: "Один"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 3,
                xpReward: 5,
                promptText: "Какое это число?",
                correctAnswer: "Один",
                options: ["Один", "Два", "Три", "Четыре"],
                gestureId: "Один"
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 4,
                xpReward: 5,
                promptText: "Число Два",
                correctAnswer: "",
                theoryContent:
    """
    Число «Два» — поднятые указательный и средний пальцы.
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 5,
                xpReward: 10,
                promptText: "Покажите число «Два»",
                correctAnswer: "Два",
                gestureId: "Два"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 6,
                xpReward: 5,
                promptText: "Какое это число?",
                correctAnswer: "Два",
                options: ["Один", "Два", "Три", "Четыре"],
                gestureId: "Два"
            )
        ]

        unit2.lessons.append(lesson2_1)

        // MARK: Lesson 2.2

        let lesson2_2 = Lesson(
            title: "Числа 3-5",
            subtitle: "Продолжаем счет",
            orderIndex: 1,
            xpReward: 55,
            estimatedMinutes: 10
        )

        lesson2_2.tasks = [

            LessonTask(
                taskType: .theory,
                orderIndex: 0,
                xpReward: 5,
                promptText: "Повторение",
                correctAnswer: "",
                theoryContent:
    """
    Повторим:
    • Один
    • Два
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 1,
                xpReward: 10,
                promptText: "Покажите число «Один»",
                correctAnswer: "Один",
                gestureId: "Один"
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 2,
                xpReward: 10,
                promptText: "Покажите число «Два»",
                correctAnswer: "Два",
                gestureId: "Два"
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 3,
                xpReward: 5,
                promptText: "Числа 3-5",
                correctAnswer: "",
                theoryContent:
    """
    Три — три поднятых пальца.
    Четыре — четыре пальца.
    Пять — раскрытая ладонь.
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 4,
                xpReward: 10,
                promptText: "Покажите число «Три»",
                correctAnswer: "Три",
                gestureId: "Три"
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 5,
                xpReward: 10,
                promptText: "Покажите число «Четыре»",
                correctAnswer: "Четыре",
                gestureId: "Четыре"
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 6,
                xpReward: 10,
                promptText: "Покажите число «Пять»",
                correctAnswer: "Пять",
                gestureId: "Пять"
            ),

            LessonTask(
                taskType: .fillBlank,
                orderIndex: 7,
                xpReward: 5,
                promptText: "Один, Два, _, Четыре",
                correctAnswer: "Три",
                options: ["Три", "Пять", "Один", "Два"]
            )
        ]

        unit2.lessons.append(lesson2_2)

        modelContext.insert(unit2)

        // MARK: - Unit 3: Базовые слова

        let unit3 = Unit(
            title: "Базовые слова",
            subtitle: "Повседневное общение",
            icon: "person.2.fill",
            orderIndex: 2,
            isUnlocked: false
        )

        // MARK: Lesson 3.1

        let lesson3_1 = Lesson(
            title: "Привет и Пока",
            subtitle: "Приветствия",
            orderIndex: 0,
            xpReward: 55,
            estimatedMinutes: 10
        )

        lesson3_1.tasks = [

            LessonTask(
                taskType: .theory,
                orderIndex: 0,
                xpReward: 5,
                promptText: "Приветствия",
                correctAnswer: "",
                theoryContent:
    """
    Жесты приветствия используются ежедневно.

    Сегодня изучим:
    • Привет
    • Пока
    """
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 1,
                xpReward: 5,
                promptText: "Жест «Привет»",
                correctAnswer: "",
                theoryContent:
    """
    Жест «Привет» выполняется движением руки вперед.

    Посмотрите на траекторию движения.
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 2,
                xpReward: 10,
                promptText: "Покажите жест «Привет»",
                correctAnswer: "Привет",
                gestureId: "Привет"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 3,
                xpReward: 5,
                promptText: "Что означает жест?",
                correctAnswer: "Привет",
                options: ["Привет", "Пока", "Спасибо", "Вода"],
                gestureId: "Привет"
            ),

            LessonTask(
                taskType: .theory,
                orderIndex: 4,
                xpReward: 5,
                promptText: "Жест «Пока»",
                correctAnswer: "",
                theoryContent:
    """
    Жест «Пока» похож на мах рукой при прощании.
    """
            ),

            LessonTask(
                taskType: .gestureCamera,
                orderIndex: 5,
                xpReward: 10,
                promptText: "Покажите жест «Пока»",
                correctAnswer: "Пока",
                gestureId: "Пока"
            ),

            LessonTask(
                taskType: .gestureToMeaning,
                orderIndex: 6,
                xpReward: 5,
                promptText: "Что означает жест?",
                correctAnswer: "Пока",
                options: ["Привет", "Пока", "Спасибо", "Вода"],
                gestureId: "Пока"
            ),

            // Повторение
            LessonTask(
                taskType: .meaningToGesture,
                orderIndex: 7,
                xpReward: 5,
                promptText: "Выберите жест «Привет»",
                correctAnswer: "Привет",
                options: ["Привет", "Пока", "Спасибо", "Вода"]
            )
        ]

        unit3.lessons.append(lesson3_1)

        modelContext.insert(unit3)

        saveContext()
        loadUnits()
    }

    // MARK: - Private

    private func saveContext() {
        do {
            try modelContext.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }

    private func normalizeToNearestFive(_ value: Int) -> Int {
        Int((Double(value) / 5.0).rounded()) * 5
    }
}
