//
//  AutoDismissKeyboardModifier.swift
//  Videos
//
//  Created by Abraham Friedman on 12/21/26.
//

import SwiftUI
import UIKit

// Examples:
//
//    NavigationStack {
//        List {
//            // ...
//        }
//        .navigationTitle("My Collection")
//        .searchable(text: $searchText, prompt: "Search titles")
//        .autoDismissKeyboard(watching: searchText)
//    }
//
//    NavigationStack {
//        Form {
//            // ...
//        }
//        .autoDismissKeyboard(watching: "\(title)\(notes)")
//    }
struct AutoDismissKeyboardModifier<Trigger: Equatable>: ViewModifier {
    let trigger: Trigger
    let delay: Duration
    
    func body(content: Content) -> some View {
        content
            .task(id: trigger) {
                do {
                    try await Task.sleep(for: delay)
                    dismissKeyboard()
                } catch {
                    // Task was cancelled because the user typed another character
                }
            }
    }
    
    private func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}

extension View {
    /// Automatically dismisses the keyboard after the user pauses typing for the specified duration.
    func autoDismissKeyboard<Trigger: Equatable>(
        watching trigger: Trigger,
        after delay: Duration = .seconds(2.5)
    ) -> some View {
        modifier(AutoDismissKeyboardModifier(trigger: trigger, delay: delay))
    }
}
