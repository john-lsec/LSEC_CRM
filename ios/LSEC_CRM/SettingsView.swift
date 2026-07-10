//
//  SettingsView.swift
//  LSEC_CRM
//
//  Authentication. The app talks to the same backend API as the web app at a
//  fixed base URL (see AppStore.baseURL); you sign in with the same
//  email/password and login endpoint the web app uses. Once signed in you
//  stay signed in (the session renews itself) until you tap Sign Out.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore

    @AppStorage("appearanceMode") private var appearanceMode = AppearanceMode.system.rawValue
    @State private var email = ""
    @State private var password = ""
    @State private var working = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Theme", selection: $appearanceMode) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.label).tag(mode.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Appearance")
                } footer: {
                    Text("System follows your device's light/dark setting; Light and Dark override it.")
                }

                Section {
                    LabeledField("Email") {
                        TextField("you@company.com", text: $email)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.emailAddress)
                    }
                    LabeledField("Password") {
                        SecureField("••••••••", text: $password)
                    }
                } header: {
                    Text("Authentication")
                } footer: {
                    Text("Signs in against \(AuthService.loginEndpoint(from: store.baseURL)) with your email and password — the same endpoint the web app uses. You'll stay signed in on this device until you sign out.")
                }

                Section {
                    Button {
                        Task { await connect() }
                    } label: {
                        HStack {
                            if working { ProgressView().padding(.trailing, 6) }
                            Text("Sign In & Connect")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    .disabled(working)
                }

                if store.isConfigured {
                    Section("Status") {
                        HStack {
                            Text("Signed in as")
                            Spacer()
                            Text(store.currentUserName).foregroundColor(Theme.muted)
                        }
                        Button("Reload Data") { Task { await store.reload() } }
                        Button("Sign Out", role: .destructive) {
                            store.signOut()
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                if email.isEmpty, let saved = Keychain.load() { email = saved.email }
            }
        }
    }

    private func connect() async {
        working = true
        defer { working = false }

        do {
            try await store.signIn(email: email, password: password)
        } catch {
            store.show(error)
            return
        }

        password = ""
        store.hasLoaded = false
        await store.reload()
        if store.hasLoaded { store.show("Connected") }
    }
}
