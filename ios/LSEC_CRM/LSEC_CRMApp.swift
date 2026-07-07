//
//  LSEC_CRMApp.swift
//  LSEC_CRM
//
//  iOS port of the web "CRM - Construction Management" page (crm.html).
//  It talks to the SAME backend REST API (Netlify function over Neon Postgres)
//  that the web app uses, so it reads and writes the same database.
//

import SwiftUI

/// User-selectable appearance override, persisted in UserDefaults and
/// editable from the Settings tab.
enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }

    /// nil means "follow the device setting".
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

@main
struct LSEC_CRMApp: App {
    @StateObject private var store = AppStore()
    @AppStorage("appearanceMode") private var appearanceMode = AppearanceMode.system.rawValue

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(AppearanceMode(rawValue: appearanceMode)?.colorScheme)
        }
    }
}
