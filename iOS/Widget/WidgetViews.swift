import SwiftUI
import WidgetKit

// MARK: - Entry View (routes to the right family)

struct WidgetEntryView: View {
	@Environment(\.widgetFamily) var family
	let entry: UsageEntry

	var body: some View {
		switch family {
		case .accessoryRectangular:
			RectangularWidgetView(usage: entry.usage)
		case .accessoryInline:
			InlineWidgetView(usage: entry.usage)
		case .systemSmall:
			SmallWidgetView(usage: entry.usage)
		default:
			SmallWidgetView(usage: entry.usage)
		}
	}
}

// MARK: - Lock Screen: Rectangular (3 lines)

struct RectangularWidgetView: View {
	let usage: ClaudeUsageData?

	var body: some View {
		if let usage {
			VStack(alignment: .leading, spacing: 2) {
				HStack(spacing: 4) {
					Text("Session")
						.font(.caption2)
						.frame(width: 48, alignment: .leading)
					if let cd = countdown(usage.sessionResetTime) {
						Text("\(fmt(usage.effectiveSessionPercentage))%")
							.font(.caption2.bold().monospacedDigit())
						Text(cd)
							.font(.caption2.monospacedDigit())
							.frame(maxWidth: .infinity, alignment: .trailing)
					} else {
						Text("reset")
							.font(.caption2)
							.foregroundStyle(.secondary)
					}
				}

				HStack(spacing: 4) {
					Text("Weekly")
						.font(.caption2)
						.frame(width: 48, alignment: .leading)
					if let cd = countdown(usage.weeklyResetTime) {
						Text("\(fmt(usage.weeklyPercentage))%")
							.font(.caption2.bold().monospacedDigit())
						Text(cd)
							.font(.caption2.monospacedDigit())
							.frame(maxWidth: .infinity, alignment: .trailing)
					} else {
						Text("reset")
							.font(.caption2)
							.foregroundStyle(.secondary)
					}
				}

				HStack(spacing: 4) {
					if usage.hasExtraUsage {
						Text("Extra")
							.font(.caption2)
							.frame(width: 48, alignment: .leading)
						Text("\(fmt(usage.extraUsagePercentage))%")
							.font(.caption2.bold().monospacedDigit())
					} else {
						Text("Sonnet")
							.font(.caption2)
							.frame(width: 48, alignment: .leading)
						Text("\(fmt(usage.sonnetWeeklyPercentage))%")
							.font(.caption2.bold().monospacedDigit())
					}
					Spacer()
					Text(lastUpdatedLabel(usage.lastUpdated))
						.font(.system(size: 7).monospacedDigit())
						.foregroundStyle(.secondary)
					Button(intent: RefreshButtonIntent()) {
						Image(systemName: "arrow.clockwise")
							.font(.caption2)
					}
					.buttonStyle(.plain)
				}
			}
		} else {
			Text("No data — open app")
				.font(.caption2)
		}
	}
}

// MARK: - Lock Screen: Inline (single line)

struct InlineWidgetView: View {
	let usage: ClaudeUsageData?

	var body: some View {
		if let usage {
			if usage.hasExtraUsage {
				Text("S:\(fmt(usage.effectiveSessionPercentage))% W:\(fmt(usage.weeklyPercentage))% Ex:\(fmt(usage.extraUsagePercentage))%")
			} else {
				Text("S:\(fmt(usage.effectiveSessionPercentage))% W:\(fmt(usage.weeklyPercentage))% Son:\(fmt(usage.sonnetWeeklyPercentage))%")
			}
		} else {
			Text("Claude — no data")
		}
	}
}

// MARK: - Home Screen: Small

struct SmallWidgetView: View {
	let usage: ClaudeUsageData?

	var body: some View {
		if let usage {
			VStack(alignment: .leading, spacing: 8) {
				HStack {
					Text("Claude")
						.font(.caption.bold())
					Spacer()
					Text(lastUpdatedLabel(usage.lastUpdated))
						.font(.system(size: 8).monospacedDigit())
						.foregroundStyle(.secondary)
					Button(intent: RefreshButtonIntent()) {
						Image(systemName: "arrow.clockwise")
							.font(.caption2)
					}
					.buttonStyle(.plain)
				}

				UsageRow(
					label: "Session",
					pct: usage.effectiveSessionPercentage,
					resetTime: usage.sessionResetTime
				)
				UsageRow(
					label: "Weekly",
					pct: usage.weeklyPercentage,
					resetTime: usage.weeklyResetTime
				)
				if usage.hasExtraUsage {
					UsageRow(
						label: "Extra",
						pct: usage.extraUsagePercentage,
						subtitle: usage.extraUsageSubtitle,
						resetTime: nil
					)
				} else {
					UsageRow(
						label: "Sonnet",
						pct: usage.sonnetWeeklyPercentage,
						resetTime: usage.sonnetWeeklyResetTime
					)
				}
			}
			.font(.caption2)
		} else {
			VStack(spacing: 8) {
				Image(systemName: "chart.bar.fill")
					.font(.title3)
				Text("Open app to\nconfigure")
					.font(.caption2)
					.multilineTextAlignment(.center)
			}
		}
	}
}

struct UsageRow: View {
	let label: String
	let pct: Double
	var subtitle: String? = nil
	let resetTime: Date?

	private var isExpired: Bool {
		guard let resetTime else { return false }
		return resetTime <= Date()
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 2) {
			HStack {
				Text(label)
					.foregroundStyle(.secondary)
				Spacer()
				if isExpired {
					Text("reset")
						.foregroundStyle(.secondary)
				} else {
					Text("\(fmt(pct))%")
						.bold()
						.monospacedDigit()
						.foregroundStyle(colorForPct(pct))
				}
			}
			if isExpired {
				ProgressView(value: 0, total: 100)
					.tint(.secondary)
			} else {
				ProgressView(value: min(pct, 100), total: 100)
					.tint(colorForPct(pct))
			}
			if let subtitle {
				Text(subtitle)
					.font(.system(size: 9))
					.foregroundStyle(.tertiary)
			} else if let resetTime, let cd = countdown(resetTime) {
				Text(cd)
					.font(.system(size: 9).monospacedDigit())
					.foregroundStyle(.tertiary)
			}
		}
	}

	private func colorForPct(_ p: Double) -> Color {
		if p < 50 { return .green }
		if p < 80 { return .orange }
		return .red
	}
}

// MARK: - Helpers

/// Human-readable countdown: "2:41:03" for <24h, "3d 4h" for longer, "—" if expired
private func countdown(_ date: Date) -> String? {
	let remaining = date.timeIntervalSince(.now)
	if remaining <= 0 { return nil }
	let h = Int(remaining) / 3600
	let m = (Int(remaining) % 3600) / 60
	if h >= 24 {
		let d = h / 24
		let rh = h % 24
		return rh > 0 ? "\(d)d \(rh)h" : "\(d)d"
	}
	let s = Int(remaining) % 60
	return String(format: "%d:%02d:%02d", h, m, s)
}

private func lastUpdatedLabel(_ date: Date) -> String {
	let cal = Calendar.current
	let time = date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(Locale(identifier: "en_GB")))
	if cal.isDateInToday(date) { return time }
	if cal.isDateInYesterday(date) { return "\(time) yest" }
	let days = cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: .now)).day ?? 0
	return "\(time) \(days)d ago"
}

private func fmt(_ value: Double) -> String {
	if value == 0 { return "0" }
	if value >= 99.95 { return "100" }
	// Show one decimal only when it's informative
	if value < 10 {
		let rounded = (value * 10).rounded() / 10
		return rounded.truncatingRemainder(dividingBy: 1) == 0
			? String(format: "%.0f", rounded)
			: String(format: "%.1f", rounded)
	}
	return String(format: "%.0f", value)
}

// MARK: - Preview

#Preview("Rectangular", as: .accessoryRectangular) {
	ClaudeUsageWidget()
} timeline: {
	UsageEntry(date: .now, usage: .empty)
	UsageEntry(date: .now, usage: ClaudeUsageData(
		sessionPercentage: 73.2,
		sessionResetTime: Date().addingTimeInterval(2.5 * 3600),
		weeklyPercentage: 45,
		weeklyResetTime: Date().addingTimeInterval(3 * 24 * 3600),
		opusWeeklyPercentage: 0,
		sonnetWeeklyPercentage: 30,
		sonnetWeeklyResetTime: nil,
		lastUpdated: Date()
	))
}

#Preview("Small", as: .systemSmall) {
	ClaudeUsageWidget()
} timeline: {
	UsageEntry(date: .now, usage: ClaudeUsageData(
		sessionPercentage: 73.2,
		sessionResetTime: Date().addingTimeInterval(2.5 * 3600),
		weeklyPercentage: 45,
		weeklyResetTime: Date().addingTimeInterval(3 * 24 * 3600),
		opusWeeklyPercentage: 0,
		sonnetWeeklyPercentage: 30,
		sonnetWeeklyResetTime: nil,
		lastUpdated: Date()
	))
}
