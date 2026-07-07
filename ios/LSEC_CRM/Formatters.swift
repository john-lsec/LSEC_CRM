//
//  Formatters.swift
//  LSEC_CRM
//
//  Equivalents of the web app's formatCurrency / formatDate / formatDateTime
//  and the numeric coercion used throughout crm.html.
//

import Foundation
import SwiftUI

enum Fmt {
    static func toNumber(_ value: Double?) -> Double { value ?? 0 }

    private static let currencyFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.maximumFractionDigits = 0
        f.minimumFractionDigits = 0
        return f
    }()

    static func currency(_ value: Double?) -> String {
        currencyFormatter.string(from: NSNumber(value: value ?? 0)) ?? "$0"
    }

    // Parses the timestamp / date strings returned by Postgres via the API.
    static func parse(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }

        // ISO8601 with/without fractional seconds.
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: raw) { return d }
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: raw) { return d }

        for fmt in ["yyyy-MM-dd'T'HH:mm:ss.SSSZ",
                    "yyyy-MM-dd'T'HH:mm:ssZ",
                    "yyyy-MM-dd'T'HH:mm:ss",
                    "yyyy-MM-dd HH:mm:ss.SSSZ",
                    "yyyy-MM-dd HH:mm:ss",
                    "yyyy-MM-dd"] {
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US_POSIX")
            df.timeZone = TimeZone(identifier: "UTC")
            df.dateFormat = fmt
            if let d = df.date(from: raw) { return d }
        }
        // Date-only fallback (first 10 chars).
        if raw.count >= 10 {
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US_POSIX")
            df.dateFormat = "yyyy-MM-dd"
            if let d = df.date(from: String(raw.prefix(10))) { return d }
        }
        return nil
    }

    private static let dateOut: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    private static let dateTimeOut: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy h:mm a"
        return f
    }()

    static func date(_ raw: String?) -> String {
        guard let d = parse(raw) else { return "N/A" }
        return dateOut.string(from: d)
    }

    static func dateTime(_ raw: String?) -> String {
        guard let d = parse(raw) else { return "" }
        return dateTimeOut.string(from: d)
    }

    static func initials(_ name: String?) -> String {
        let parts = (name ?? "?").split(separator: " ")
        let letters = parts.compactMap { $0.first }
        return String(letters).uppercased().prefix(2).description
    }
}

// Hex color helper (mirrors the CSS palette used in crm.html).
extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255,
            opacity: alpha
        )
    }

    /// Adaptive color that resolves to a different hex value in light vs.
    /// dark mode, following the current trait environment.
    init(light: UInt, dark: UInt) {
        self.init(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xff) / 255,
                green: CGFloat((hex >> 8) & 0xff) / 255,
                blue: CGFloat(hex & 0xff) / 255,
                alpha: 1
            )
        })
    }
}

// Shared palette approximating the web theme variables. Every role adapts
// between light and dark mode so text keeps readable contrast against the
// surface it sits on (the zinc scale, inverted for dark mode).
enum Theme {
    /// Primary text: near-black on light, near-white on dark.
    static let dark = Color(light: 0x18181b, dark: 0xf4f4f5)
    /// Card / control surfaces.
    static let surface = Color(light: 0xffffff, dark: 0x232327)
    /// Page background, board columns, and subtle chips.
    static let surfaceHover = Color(light: 0xf4f4f5, dark: 0x141416)
    static let border = Color(light: 0xe4e4e7, dark: 0x3f3f46)
    /// Secondary/caption text.
    static let muted = Color(light: 0x71717a, dark: 0xa1a1aa)
    static let secondary = Color(light: 0x52525b, dark: 0xd4d4d8)
    /// Prominent button background — stays dark in both modes so the white
    /// label remains readable (unlike `dark`, which inverts).
    static let accent = Color(light: 0x18181b, dark: 0x52525b)
    static let danger = Color(hex: 0xef4444)
    static let warning = Color(hex: 0xf59e0b)
    static let info = Color(hex: 0x3b82f6)
    static let success = Color(hex: 0x22c55e)

    // One step lighter in dark mode so gradient headers and accent cards
    // stand off the near-black page background.
    static let headerGradient = LinearGradient(
        colors: [Color(light: 0x18181b, dark: 0x27272a),
                 Color(light: 0x27272a, dark: 0x3f3f46),
                 Color(light: 0x3f3f46, dark: 0x52525b)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}
