import SwiftUI

struct LoginView: View {
	@ObservedObject var viewModel: UsageViewModel
	@State private var keyInput = ""
	@FocusState private var isFocused: Bool

	var body: some View {
		NavigationStack {
			VStack(spacing: 24) {
				Spacer()

				Image(systemName: "chart.bar.fill")
					.font(.system(size: 48))
					.foregroundStyle(.tint)

				Text("Claude Usage")
					.font(.title.bold())

				Text("Paste your session key from claude.ai to get started.")
					.font(.subheadline)
					.foregroundStyle(.secondary)
					.multilineTextAlignment(.center)
					.padding(.horizontal, 32)

				VStack(alignment: .leading, spacing: 8) {
					Text("Session Key")
						.font(.caption)
						.foregroundStyle(.secondary)

					TextField("sk-ant-...", text: $keyInput)
						.textFieldStyle(.roundedBorder)
						.textContentType(.password)
						.autocorrectionDisabled()
						.textInputAutocapitalization(.never)
						.focused($isFocused)
				}
				.padding(.horizontal, 24)

				if let error = viewModel.error {
					Text(error)
						.font(.caption)
						.foregroundStyle(.red)
						.padding(.horizontal, 24)
				}

				Button {
					Task { await viewModel.login(sessionKey: keyInput) }
				} label: {
					if viewModel.isLoading {
						ProgressView()
							.frame(maxWidth: .infinity)
					} else {
						Text("Connect")
							.frame(maxWidth: .infinity)
					}
				}
				.buttonStyle(.borderedProminent)
				.disabled(keyInput.isEmpty || viewModel.isLoading)
				.padding(.horizontal, 24)

				Spacer()

				VStack(spacing: 4) {
					Text("How to get your session key:")
						.font(.caption.bold())
					Text("claude.ai → DevTools → Application → Cookies → sessionKey")
						.font(.caption2)
						.foregroundStyle(.secondary)
				}
				.padding(.bottom, 16)
			}
			.navigationBarTitleDisplayMode(.inline)
		}
	}
}
