import SwiftUI

struct UsageDashboardView: View {
	@ObservedObject var viewModel: UsageViewModel

	var body: some View {
		NavigationStack {
			ScrollView {
				if let usage = viewModel.usage {
					TimelineView(.periodic(from: .now, by: 30)) { context in
						VStack(spacing: 16) {
							UsageCard(
								title: "Session (5h)",
								percentage: usage.sessionResetTime > context.date ? usage.sessionPercentage : 0,
								resetTime: usage.sessionResetTime,
								now: context.date,
								tint: colorForPercentage(usage.sessionResetTime > context.date ? usage.sessionPercentage : 0)
							)

							UsageCard(
								title: "Weekly",
								percentage: usage.weeklyPercentage,
								resetTime: usage.weeklyResetTime,
								now: context.date,
								tint: colorForPercentage(usage.weeklyPercentage)
							)

							UsageCard(
								title: "Sonnet Weekly",
								percentage: usage.sonnetWeeklyPercentage,
								resetTime: usage.sonnetWeeklyResetTime,
								now: context.date,
								tint: colorForPercentage(usage.sonnetWeeklyPercentage)
							)

							if usage.hasExtraUsage {
								UsageCard(
									title: "Extra Usage",
									percentage: usage.extraUsagePercentage,
									subtitle: usage.extraUsageSubtitle,
									resetTime: nil,
									now: context.date,
									tint: colorForPercentage(usage.extraUsagePercentage)
								)
							}

							Text("Last updated \(usage.lastUpdated.formatted(.relative(presentation: .named)))")
								.font(.caption2)
								.foregroundStyle(.tertiary)
						}
					}
					.padding()
				} else {
					ContentUnavailableView(
						"No Data",
						systemImage: "arrow.clockwise",
						description: Text("Pull to refresh or tap the refresh button")
					)
				}
			}
			.refreshable { await viewModel.refresh() }
			.navigationTitle("Claude Usage")
			.toolbar {
				ToolbarItem(placement: .topBarTrailing) {
					if viewModel.isLoading {
						ProgressView()
					} else {
						Button {
							Task { await viewModel.refresh() }
						} label: {
							Image(systemName: "arrow.clockwise")
						}
					}
				}
				ToolbarItem(placement: .topBarLeading) {
					Menu {
						Button("Logout", role: .destructive) {
							viewModel.logout()
						}
					} label: {
						Image(systemName: "ellipsis.circle")
					}
				}
			}
			.overlay {
				if let error = viewModel.error {
					VStack {
						Spacer()
						Text(error)
							.font(.caption)
							.padding(12)
							.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
							.padding()
					}
				}
			}
		}
	}

	private func colorForPercentage(_ pct: Double) -> Color {
		if pct < 50 { return .green }
		if pct < 80 { return .orange }
		return .red
	}
}

// MARK: - Usage Card

struct UsageCard: View {
	let title: String
	let percentage: Double
	var subtitle: String? = nil
	let resetTime: Date?
	let now: Date
	let tint: Color

	private var isExpired: Bool {
		guard let resetTime else { return false }
		return resetTime <= now
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			HStack {
				VStack(alignment: .leading, spacing: 2) {
					Text(title)
						.font(.headline)
					if let subtitle {
						Text(subtitle)
							.font(.caption)
							.foregroundStyle(.secondary)
					}
				}
				Spacer()
				if isExpired {
					Text("0% used")
						.font(.title3.bold().monospacedDigit())
						.foregroundStyle(.secondary)
				} else {
					Text("\(fmt(percentage))% used")
						.font(.title3.bold().monospacedDigit())
						.foregroundStyle(tint)
				}
			}

			if isExpired {
				ProgressView(value: 0, total: 100)
					.tint(.secondary)
			} else {
				ProgressView(value: min(percentage, 100), total: 100)
					.tint(tint)
			}

			if let resetTime {
				HStack {
					Image(systemName: "clock")
						.font(.caption2)
					if isExpired {
						Text("Reset window expired")
					} else {
						Text("Resets in \(countdownString(to: resetTime, from: now))")
					}
				}
				.font(.caption)
				.foregroundStyle(.secondary)
			}
		}
		.padding()
		.background(.quaternary.opacity(0.3), in: RoundedRectangle(cornerRadius: 12))
	}
}

private func countdownString(to date: Date, from now: Date) -> String {
	let remaining = date.timeIntervalSince(now)
	if remaining <= 0 { return "now" }
	let h = Int(remaining) / 3600
	let m = (Int(remaining) % 3600) / 60
	if h >= 24 {
		let d = h / 24
		let rh = h % 24
		return rh > 0 ? "\(d)d \(rh)h" : "\(d)d"
	}
	if h > 0 {
		return m > 0 ? "\(h)h \(m)m" : "\(h)h"
	}
	return "\(m)m"
}

private func fmt(_ value: Double) -> String {
	if value == 0 { return "0" }
	if value >= 99.95 { return "100" }
	if value < 10 {
		let rounded = (value * 10).rounded() / 10
		return rounded.truncatingRemainder(dividingBy: 1) == 0
			? String(format: "%.0f", rounded)
			: String(format: "%.1f", rounded)
	}
	return String(format: "%.0f", value)
}
