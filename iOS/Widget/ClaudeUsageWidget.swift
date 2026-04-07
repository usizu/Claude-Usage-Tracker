import WidgetKit
import SwiftUI

@main
struct ClaudeUsageWidgetBundle: WidgetBundle {
	var body: some Widget {
		ClaudeUsageWidget()
	}
}

struct ClaudeUsageWidget: Widget {
	let kind = "ClaudeUsageWidget"

	var body: some WidgetConfiguration {
		AppIntentConfiguration(
			kind: kind,
			intent: RefreshUsageIntent.self,
			provider: UsageTimelineProvider()
		) { entry in
			WidgetEntryView(entry: entry)
				.containerBackground(.fill.tertiary, for: .widget)
		}
		.configurationDisplayName("Claude Usage")
		.description("Session and weekly usage at a glance.")
		.supportedFamilies([
			.accessoryRectangular,
			.accessoryInline,
			.systemSmall,
		])
	}
}
