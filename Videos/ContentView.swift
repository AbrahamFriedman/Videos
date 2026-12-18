import SwiftUI

struct ContentView: View {
    @Environment(DropboxAuthManager.self) private var dropboxAuthManager

    var body: some View {
        if !dropboxAuthManager.hasCredentials {
            CredentialsSetupView()
        } else if !dropboxAuthManager.isAuthenticated {
            SignInView()
        } else {
            MainView()
        }
    }
}
