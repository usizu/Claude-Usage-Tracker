import AppIntents
import WidgetKit

/// Tap-to-refresh intent. When the user taps the widget, this triggers a
/// timeline reload which fetches fresh data from the Claude API.
struct RefreshUsageIntent: WidgetConfigurationIntent {
	static var title: LocalizedStringResource = "Refresh Usage"
	static var description: IntentDescription = "Fetches the latest Claude usage data"
}

/// Interactive button intent for the widget — triggers a manual refresh.
struct RefreshButtonIntent: AppIntent {
	static var title: LocalizedStringResource = "Refresh"
	static var description: IntentDescription = "Refresh Claude usage data"

	func perform() async throws -> some IntentResult {
		// Fetch fresh data
		let store = SessionStore.shared
		if let key = store.sessionKey, let orgId = store.organizationId {
			if let fresh = try? await ClaudeAPI.fetchUsage(sessionKey: key, organizationId: orgId) {
				store.usageData = fresh
			}
		}
		// Reload widget timelines so the UI updates
		WidgetCenter.shared.reloadAllTimelines()
		return .result()
	}
}
