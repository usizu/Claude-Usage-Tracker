import Foundation

/// Lightweight Claude API client for iOS.
/// Replicates the essential fetch logic from the macOS app's ClaudeAPIService
/// without any macOS-specific dependencies.
enum ClaudeAPI {
	static let baseURL = "https://claude.ai/api"

	// MARK: - Public

	/// Validates a session key by fetching organizations. Returns the first org UUID.
	static func fetchOrganizationId(sessionKey: String) async throws -> String {
		let data = try await request(endpoint: "/organizations", sessionKey: sessionKey)
		let orgs = try JSONDecoder().decode([AccountInfo].self, from: data)
		guard let first = orgs.first else {
			throw ClaudeAPIError.noOrganizations
		}
		return first.uuid
	}

	/// Fetches current usage data for the given session key and org.
	static func fetchUsage(sessionKey: String, organizationId: String) async throws -> ClaudeUsageData {
		let data = try await request(
			endpoint: "/organizations/\(organizationId)/usage",
			sessionKey: sessionKey
		)
		var usage = try parseUsageResponse(data)

		// Fetch extra usage (overage spend limit) — optional, don't fail the whole request
		if let overageData = try? await request(
			endpoint: "/organizations/\(organizationId)/overage_spend_limit",
			sessionKey: sessionKey
		),
		   let overage = try? JSONDecoder().decode(OverageSpendLimitResponse.self, from: overageData),
		   overage.isEnabled == true {
			usage.costUsed = overage.usedCredits
			usage.costLimit = overage.monthlyCreditLimit
			usage.costCurrency = overage.currency
		}

		return usage
	}

	// MARK: - Networking

	private static func request(endpoint: String, sessionKey: String) async throws -> Data {
		guard let url = URL(string: baseURL + endpoint) else {
			throw ClaudeAPIError.invalidURL
		}

		var req = URLRequest(url: url)
		req.setValue("sessionKey=\(sessionKey)", forHTTPHeaderField: "Cookie")
		req.setValue("application/json", forHTTPHeaderField: "Accept")
		req.httpMethod = "GET"
		req.timeoutInterval = 30

		let (data, response) = try await URLSession.shared.data(for: req)

		guard let http = response as? HTTPURLResponse else {
			throw ClaudeAPIError.invalidResponse
		}

		switch http.statusCode {
		case 200:
			return data
		case 401, 403:
			throw ClaudeAPIError.unauthorized
		case 429:
			throw ClaudeAPIError.rateLimited
		case 500...599:
			throw ClaudeAPIError.serverError(http.statusCode)
		default:
			throw ClaudeAPIError.unexpectedStatus(http.statusCode)
		}
	}

	// MARK: - Parsing

	/// Mirrors the macOS app's parseUsageResponse — parses the JSON dict with
	/// five_hour, seven_day, seven_day_opus, seven_day_sonnet keys.
	private static func parseUsageResponse(_ data: Data) throws -> ClaudeUsageData {
		guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
			throw ClaudeAPIError.parseFailed
		}

		let isoFormatter = ISO8601DateFormatter()
		isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

		// Session (five_hour)
		var sessionPercentage = 0.0
		var sessionResetTime = Date().addingTimeInterval(5 * 3600)
		if let fiveHour = json["five_hour"] as? [String: Any] {
			sessionPercentage = parseUtilization(fiveHour["utilization"])
			if let resets = fiveHour["resets_at"] as? String {
				sessionResetTime = isoFormatter.date(from: resets) ?? sessionResetTime
			}
		}

		// Weekly (seven_day)
		var weeklyPercentage = 0.0
		var weeklyResetTime = Date().addingTimeInterval(7 * 24 * 3600)
		if let sevenDay = json["seven_day"] as? [String: Any] {
			weeklyPercentage = parseUtilization(sevenDay["utilization"])
			if let resets = sevenDay["resets_at"] as? String {
				weeklyResetTime = isoFormatter.date(from: resets) ?? weeklyResetTime
			}
		}

		// Opus (seven_day_opus)
		var opusPercentage = 0.0
		if let opus = json["seven_day_opus"] as? [String: Any] {
			opusPercentage = parseUtilization(opus["utilization"])
		}

		// Sonnet (seven_day_sonnet)
		var sonnetPercentage = 0.0
		var sonnetResetTime: Date? = nil
		if let sonnet = json["seven_day_sonnet"] as? [String: Any] {
			sonnetPercentage = parseUtilization(sonnet["utilization"])
			if let resets = sonnet["resets_at"] as? String {
				sonnetResetTime = isoFormatter.date(from: resets)
			}
		}

		return ClaudeUsageData(
			sessionPercentage: sessionPercentage,
			sessionResetTime: sessionResetTime,
			weeklyPercentage: weeklyPercentage,
			weeklyResetTime: weeklyResetTime,
			opusWeeklyPercentage: opusPercentage,
			sonnetWeeklyPercentage: sonnetPercentage,
			sonnetWeeklyResetTime: sonnetResetTime,
			lastUpdated: Date()
		)
	}

	/// Handles utilization as either Double (0.0–1.0) or String, converting to 0–100 percentage.
	private static func parseUtilization(_ value: Any?) -> Double {
		guard let value else { return 0 }
		if let d = value as? Double {
			return d > 1 ? d : d * 100
		}
		if let s = value as? String, let d = Double(s) {
			return d > 1 ? d : d * 100
		}
		return 0
	}
}

// MARK: - Types

struct AccountInfo: Codable {
	let uuid: String
	let name: String
}

struct OverageSpendLimitResponse: Codable {
	let monthlyCreditLimit: Double?
	let currency: String?
	let usedCredits: Double?
	let isEnabled: Bool?

	enum CodingKeys: String, CodingKey {
		case monthlyCreditLimit = "monthly_credit_limit"
		case currency
		case usedCredits = "used_credits"
		case isEnabled = "is_enabled"
	}
}

enum ClaudeAPIError: LocalizedError {
	case invalidURL
	case invalidResponse
	case unauthorized
	case rateLimited
	case serverError(Int)
	case unexpectedStatus(Int)
	case noOrganizations
	case parseFailed

	var errorDescription: String? {
		switch self {
		case .invalidURL: "Invalid API URL"
		case .invalidResponse: "Invalid response from server"
		case .unauthorized: "Session key is invalid or expired"
		case .rateLimited: "Rate limited — try again shortly"
		case .serverError(let code): "Server error (\(code))"
		case .unexpectedStatus(let code): "Unexpected response (\(code))"
		case .noOrganizations: "No organizations found for this account"
		case .parseFailed: "Failed to parse usage data"
		}
	}
}
