import WidgetKit
import AppIntents

struct UsageEntry: TimelineEntry {
	let date: Date
	let usage: ClaudeUsageData?
}

struct UsageTimelineProvider: AppIntentTimelineProvider {
	typealias Entry = UsageEntry
	typealias Intent = RefreshUsageIntent

	func placeholder(in context: Context) -> UsageEntry {
		UsageEntry(date: .now, usage: .empty)
	}

	func snapshot(for configuration: RefreshUsageIntent, in context: Context) async -> UsageEntry {
		let usage = SessionStore.shared.usageData ?? .empty
		return UsageEntry(date: .now, usage: usage)
	}

	/// Called on tap-to-refresh (via the AppIntent) and on initial timeline load.
	/// Fetches fresh data from the API, stores it, and returns a single entry.
	func timeline(for configuration: RefreshUsageIntent, in context: Context) async -> Timeline<UsageEntry> {
		let store = SessionStore.shared

		var usage = store.usageData

		// Attempt a fresh fetch if we have credentials
		if let key = store.sessionKey, let orgId = store.organizationId {
			if let fresh = try? await ClaudeAPI.fetchUsage(sessionKey: key, organizationId: orgId) {
				store.usageData = fresh
				usage = fresh
			}
		}

		let entry = UsageEntry(date: .now, usage: usage)

		// Schedule a refresh at the earliest upcoming reset time so the widget
		// updates when a countdown expires (avoids showing stale/negative timers).
		// Falls back to .never if no reset times are upcoming.
		let policy: TimelineReloadPolicy
		if let usage {
			let now = Date()
			let resetDates = [usage.sessionResetTime, usage.weeklyResetTime, usage.sonnetWeeklyResetTime].compactMap { $0 }
			let nextReset = resetDates.filter { $0 > now }.min()
			if let nextReset {
				policy = .after(nextReset)
			} else {
				policy = .never
			}
		} else {
			policy = .never
		}

		return Timeline(entries: [entry], policy: policy)
	}
}
