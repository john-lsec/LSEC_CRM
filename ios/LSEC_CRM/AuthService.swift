//
//  AuthService.swift
//  LSEC_CRM
//
//  Persistent sign-in. Credentials are stored in the iOS Keychain when the
//  user signs in and are used to silently obtain a fresh JWT whenever the
//  current one expires (the backend issues 7-day tokens), so the user stays
//  signed in until they explicitly sign out.
//

import Foundation
import Security

// MARK: - Keychain-backed credential store

enum Keychain {
    struct Credentials: Codable {
        let email: String
        let password: String
    }

    private static let service = "com.lsec.crm.credentials"
    private static let account = "login"

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    static func save(_ credentials: Credentials) {
        guard let data = try? JSONEncoder().encode(credentials) else { return }
        SecItemDelete(baseQuery as CFDictionary)
        var attrs = baseQuery
        attrs[kSecValueData as String] = data
        // Available after first unlock so background refreshes still work.
        attrs[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(attrs as CFDictionary, nil)
    }

    static func load() -> Credentials? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data
        else { return nil }
        return try? JSONDecoder().decode(Credentials.self, from: data)
    }

    static func clear() {
        SecItemDelete(baseQuery as CFDictionary)
    }
}

// MARK: - Login against the backend auth function

enum AuthService {
    /// Derives the login endpoint from the API Base URL the same way the web
    /// app does: the web app's API_BASE is the site origin and it POSTs to
    /// `/auth/login` (a Netlify redirect to the `auth` function). The iOS base
    /// URL is the origin followed by `/api`, so strip that suffix to recover
    /// the origin and append `/auth/login`.
    static func loginEndpoint(from base: String) -> String {
        var origin = base.trimmingCharacters(in: .whitespaces)
        while origin.hasSuffix("/") { origin.removeLast() }
        for suffix in ["/api", "/.netlify/functions"] {
            if origin.hasSuffix(suffix) {
                origin.removeLast(suffix.count)
                break
            }
        }
        while origin.hasSuffix("/") { origin.removeLast() }
        return origin + "/auth/login"
    }

    /// Signs in with email/password and returns the JWT.
    static func signIn(baseURL: String, email: String, password: String) async throws -> String {
        let urlStr = loginEndpoint(from: baseURL)
        guard let url = URL(string: urlStr) else { throw APIError(message: "Enter a valid API Base URL") }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["email": email, "password": password])

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let msg = obj["error"] as? String { throw APIError(message: msg) }
            throw APIError(message: "Sign in failed")
        }
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw APIError(message: "Unexpected sign-in response")
        }
        for key in ["token", "accessToken", "jwt", "access_token"] {
            if let t = obj[key] as? String { return t }
        }
        // Some APIs nest under "data".
        if let inner = obj["data"] as? [String: Any] {
            for key in ["token", "accessToken", "jwt"] {
                if let t = inner[key] as? String { return t }
            }
        }
        throw APIError(message: "No token found in sign-in response")
    }
}
