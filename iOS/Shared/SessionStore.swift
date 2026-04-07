import Foundation

/// Shared credential and usage storage between the iOS app and widget extension.
/// Uses App Group UserDefaults so both targets can read/write.
final class SessionStore {
	static let shared = SessionStore()

	private let defaults: UserDefaults
	private let suiteName = "group.com.claudeusagewidget.shared"

	private enum Key {
		static let sessionKey = "sessionKey"
		static let organizationId = "organizationId"
		static let usageData = "usageData"
	}

	init() {
		self.defaults = UserDefaults(suiteName: suiteName) ?? .standard
	}

	// MARK: - Credentials

	var sessionKey: String? {
		get { defaults.string(forKey: Key.sessionKey) }
		set { defaults.set(newValue, forKey: Key.sessionKey) }
	}

	var organizationId: String? {
		get { defaults.string(forKey: Key.organizationId) }
		set { defaults.set(newValue, forKey: Key.organizationId) }
	}

	var hasCredentials: Bool {
		sessionKey != nil && organizationId != nil
	}

	func clearCredentials() {
		sessionKey = nil
		organizationId = nil
		usageData = nil
	}

	// MARK: - Usage data (cached for widget reads)

	var usageData: ClaudeUsageData? {
		get {
			guard let data = defaults.data(forKey: Key.usageData) else { return nil }
			return try? JSONDecoder().decode(ClaudeUsageData.self, from: data)
		}
		set {
			if let newValue, let data = try? JSONEncoder().encode(newValue) {
				defaults.set(data, forKey: Key.usageData)
			} else {
				defaults.removeObject(forKey: Key.usageData)
			}
		}
	}
}
