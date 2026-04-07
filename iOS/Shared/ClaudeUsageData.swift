import Foundation

/// Lightweight usage data model for iOS, mirroring the essential fields from the macOS app's ClaudeUsage
struct ClaudeUsageData: Codable {
	/// Session (5-hour rolling window)
	var sessionPercentage: Double
	var sessionResetTime: Date

	/// Weekly (all models)
	var weeklyPercentage: Double
	var weeklyResetTime: Date

	/// Weekly (Opus only)
	var opusWeeklyPercentage: Double

	/// Weekly (Sonnet only)
	var sonnetWeeklyPercentage: Double
	var sonnetWeeklyResetTime: Date?

	var lastUpdated: Date

	/// Extra usage (cost-based overage)
	var costUsed: Double?
	var costLimit: Double?
	var costCurrency: String?

	var sessionRemaining: Double { max(0, 100 - sessionPercentage) }
	var weeklyRemaining: Double { max(0, 100 - weeklyPercentage) }
	var opusRemaining: Double { max(0, 100 - opusWeeklyPercentage) }
	var sonnetRemaining: Double { max(0, 100 - sonnetWeeklyPercentage) }

	/// Whether the 5-hour session window has expired (reset time is in the past)
	var isSessionExpired: Bool { sessionResetTime < Date() }

	/// Effective session percentage — 0 if the window expired
	var effectiveSessionPercentage: Double {
		isSessionExpired ? 0 : sessionPercentage
	}

	/// Whether extra usage is enabled and has data
	var hasExtraUsage: Bool {
		guard let limit = costLimit, limit > 0 else { return false }
		return true
	}

	/// Extra usage percentage (0–100)
	var extraUsagePercentage: Double {
		guard let used = costUsed, let limit = costLimit, limit > 0 else { return 0 }
		return (used / limit) * 100.0
	}

	/// Formatted extra usage subtitle (e.g. "£1.23 / £5.00")
	var extraUsageSubtitle: String? {
		guard let used = costUsed, let limit = costLimit, let currency = costCurrency, limit > 0 else { return nil }
		let sym = Self.currencySymbol(for: currency)
		return "\(sym)\(Self.fmtCurrency(used / 100.0)) / \(sym)\(Self.fmtCurrency(limit / 100.0))"
	}

	private static func fmtCurrency(_ value: Double) -> String {
		if value == value.rounded() {
			return String(format: "%.0f", value)
		}
		return String(format: "%.2f", value)
	}

	private static func currencySymbol(for code: String) -> String {
		switch code.lowercased() {
		case "usd": return "$"
		case "gbp": return "£"
		case "eur": return "€"
		case "jpy", "cny": return "¥"
		case "krw": return "₩"
		case "inr": return "₹"
		case "cad", "aud", "nzd", "sgd", "hkd": return "$"
		case "chf": return "CHF "
		case "brl": return "R$"
		default: return code.uppercased() + " "
		}
	}

	static let empty = ClaudeUsageData(
		sessionPercentage: 0,
		sessionResetTime: Date().addingTimeInterval(5 * 3600),
		weeklyPercentage: 0,
		weeklyResetTime: Date().addingTimeInterval(7 * 24 * 3600),
		opusWeeklyPercentage: 0,
		sonnetWeeklyPercentage: 0,
		sonnetWeeklyResetTime: nil,
		lastUpdated: Date()
	)
}
