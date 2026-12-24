//
//  AppSettings.swift
//  Videos
//
//  Created by Abraham Friedman on 12/20/26.
//

import SwiftUI

// MARK - dropboxPath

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

// MARK - dropboxExportPath

@propertyWrapper
struct DropboxExportPath {
    @AppStorage("dropboxExportPath")
    private var value: String = "/Videos and DVDs.json"

    var wrappedValue: String {
        get { value }
        nonmutating set { value = newValue }
    }

    var projectedValue: Binding<String> {
        $value
    }
}

// MARK - savedRevision

@propertyWrapper
struct DropboxRevision {
    @AppStorage("dropboxRevision")
    private var value: String = ""

    var wrappedValue: String {
        get { value }
        nonmutating set { value = newValue }
    }

    var projectedValue: Binding<String> {
        $value
    }
}
