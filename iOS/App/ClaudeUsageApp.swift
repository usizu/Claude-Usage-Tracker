import SwiftUI
import WidgetKit

@main
struct ClaudeUsageApp: App {
	var body: some Scene {
		WindowGroup {
			RootView()
				.onAppear {
					WidgetCenter.shared.reloadAllTimelines()
				}
		}
	}
}

struct RootView: View {
	@StateObject private var viewModel = UsageViewModel()

	var body: some View {
		if viewModel.isLoggedIn {
			UsageDashboardView(viewModel: viewModel)
		} else {
			LoginView(viewModel: viewModel)
		}
	}
}
