//
//  AppSettings.swift
//  Videos
//
//  Created by Abraham Friedman on 12/20/26.
//

import SwiftUI

@propertyWrapper
struct DropboxPath {
    @AppStorage("dropboxPath")
    private var value: String = "/Videos and DVDs.docx"

    var wrappedValue: String {
        get { value }
        nonmutating set { value = newValue }
    }

    var projectedValue: Binding<String> {
        $value
    }
}
