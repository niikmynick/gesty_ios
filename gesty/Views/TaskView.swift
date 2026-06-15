//
//  TaskView.swift
//  gesty
//
//  Created by Никита Кобик on 31.01.2026.
//


import SwiftUI

struct TaskView: View {
    let lessonNumber: Int
    let lessonTitle: String
    let totalTasks: Int
    
    @State private var currentTask: Int = 1
    
    var progress: Float {
        Float(currentTask) / Float(totalTasks)
    }
    
    func nextTask() {
        if currentTask < totalTasks {
            currentTask += 1
        }
    }
    
    var body: some View {
        VStack {
            Text("Lesson \(lessonNumber). \(lessonTitle)")
            ProgressView(value: progress)
                .progressViewStyle(.linear)
                .frame(width: 250)
                .padding(10)
                .tint(.gray)
            
            Spacer()
            
            Text("Show gesture that means")
                .font(.title2)
                .padding(.bottom, 8)
                        
            Text("L")
                .font(.largeTitle)
                .fontDesign(.rounded)
                .bold()
                .padding(.bottom, 20)
            
            Spacer()
            
            Button(action: nextTask) {
                Text("Can't use camera now")
                    .padding()
                    .tint(.gray)
            }
        }
        .padding()
        .navigationTitle("Lesson \(lessonNumber)")
    }
}

#Preview {
    TaskView(
        lessonNumber: 1,
        lessonTitle: "Practice",
        totalTasks: 10
    )
}
