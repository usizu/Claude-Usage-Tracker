import Foundation
import WidgetKit

@MainActor
final class UsageViewModel: ObservableObject {
	@Published var usage: ClaudeUsageData?
	@Published var isLoading = false
	@Published var error: String?

	private let store = SessionStore.shared

	var isLoggedIn: Bool { store.hasCredentials }

	init() {
		self.usage = store.usageData
	}

	// MARK: - Login

	func login(sessionKey: String) async {
		let trimmed = sessionKey.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !trimmed.isEmpty else {
			error = "Please enter a session key"
			return
		}

		isLoading = true
		error = nil

		do {
			let orgId = try await ClaudeAPI.fetchOrganizationId(sessionKey: trimmed)
			store.sessionKey = trimmed
			store.organizationId = orgId

			// Fetch initial usage
			let data = try await ClaudeAPI.fetchUsage(sessionKey: trimmed, organizationId: orgId)
			store.usageData = data
			usage = data
		} catch {
			self.error = error.localizedDescription
		}

		isLoading = false
	}

	func logout() {
		store.clearCredentials()
		usage = nil
		WidgetCenter.shared.reloadAllTimelines()
	}

	// MARK: - Refresh

	func refresh() async {
		guard let key = store.sessionKey, let orgId = store.organizationId else { return }

		isLoading = true
		error = nil

		do {
			let data = try await ClaudeAPI.fetchUsage(sessionKey: key, organizationId: orgId)
			store.usageData = data
			usage = data
			WidgetCenter.shared.reloadAllTimelines()
		} catch let err as ClaudeAPIError where "\(err)".contains("unauthorized") {
			self.error = "Session expired — please log in again"
			store.clearCredentials()
		} catch {
			self.error = error.localizedDescription
		}

		isLoading = false
	}
}
