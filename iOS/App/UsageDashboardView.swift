import SwiftUI

struct UsageDashboardView: View {
	@ObservedObject var viewModel: UsageViewModel

	var body: some View {
		NavigationStack {
			ScrollView {
				if let usage = viewModel.usage {
					VStack(spacing: 16) {
						UsageCard(
							title: "Session (5h)",
							percentage: usage.effectiveSessionPercentage,
							resetTime: usage.sessionResetTime,
							tint: colorForPercentage(usage.effectiveSessionPercentage)
						)

						UsageCard(
							title: "Weekly",
							percentage: usage.weeklyPercentage,
							resetTime: usage.weeklyResetTime,
							tint: colorForPercentage(usage.weeklyPercentage)
						)

						UsageCard(
							title: "Sonnet Weekly",
							percentage: usage.sonnetWeeklyPercentage,
							resetTime: usage.sonnetWeeklyResetTime,
							tint: colorForPercentage(usage.sonnetWeeklyPercentage)
						)

						Text("Last updated \(usage.lastUpdated.formatted(.relative(presentation: .named)))")
							.font(.caption2)
							.foregroundStyle(.tertiary)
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
	let resetTime: Date?
	let tint: Color

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			HStack {
				Text(title)
					.font(.headline)
				Spacer()
				Text("\(fmt(percentage))% used")
					.font(.title3.bold().monospacedDigit())
					.foregroundStyle(tint)
			}

			ProgressView(value: min(percentage, 100), total: 100)
				.tint(tint)

			if let resetTime {
				HStack {
					Image(systemName: "clock")
						.font(.caption2)
					if resetTime > Date() {
						Text("Resets ") + Text(resetTime, style: .relative) + Text(" from now")
					} else {
						Text("Reset window expired")
							.foregroundStyle(.secondary)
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
