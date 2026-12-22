//
//  AutoDismissKeyboard.swift
//  Videos
//
//  Created by Abraham Friedman on 12/21/26.
//

import SwiftUI
import UIKit

struct DebouncedSearchModifier: ViewModifier {
    let searchText: String
    @Binding var debouncedText: String
    let debounceDelay: Duration
    let keyboardDismissDelay: Duration
    
    func body(content: Content) -> some View {
        content
            .task(id: searchText) {
                // 1. Clear immediately when the user taps the search clear ('x') button
                if searchText.isEmpty {
                    debouncedText = ""
                    return
                }
                
                do {
                    // 2. Wait for the debounce delay, then update the filtered text
                    try await Task.sleep(for: debounceDelay)
                    debouncedText = searchText
                    
                    // 3. Wait for the remaining time before dismissing the keyboard
                    let remainingDelay = max(.zero, keyboardDismissDelay - debounceDelay)
                    if remainingDelay > .zero {
                        try await Task.sleep(for: remainingDelay)
                    }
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
    /// Debounces a search string and automatically dismisses the keyboard after the user pauses typing.
    func debouncedSearch(
        text: String,
        debouncedText: Binding<String>,
        debounceDelay: Duration = .milliseconds(200),
        dismissKeyboardAfter: Duration = .seconds(2.5)
    ) -> some View {
        modifier(
            DebouncedSearchModifier(
                searchText: text,
                debouncedText: debouncedText,
                debounceDelay: debounceDelay,
                keyboardDismissDelay: dismissKeyboardAfter
            )
        )
    }
}
