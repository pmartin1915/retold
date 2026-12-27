import SwiftUI

/// R6b first run: the microphone grant plus asset prefetch (R7 replaces this screen).
struct FirstRunView: View {
    let engine: LiveCaptureEngine
    let prefetch: AssetPrefetch
    let onDone: (MicrophonePermission) -> Void
    @State private var denied = false
    /// Single-flight: a second tap while the system prompt is up must not start a second request.
    @State private var requesting = false
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        // comeup 4 (F1): the first screen a new user sees is on the paper canvas with the brand
        // serif and the one primary action in the bottom bar, like every other page.
        VStack(spacing: DesignTokens.Spacing.xl) {
            Spacer()
            Image(systemName: denied ? "mic.slash" : "mic")
                .font(.system(size: 44))
                .foregroundStyle(DesignTokens.ember)
                .accessibilityHidden(true)
            Text("Retold")
                .font(.system(.largeTitle, design: DesignTokens.wordsFontDesign))
                .foregroundStyle(DesignTokens.ink)
                .accessibilityAddTraits(.isHeader)
            Text(AppCopy.micPrompt)
                .font(.title3)
                .multilineTextAlignment(.center)
            if denied {
                Text(AppCopy.micDenied)
                    .font(.footnote)
                    .foregroundStyle(DesignTokens.soft)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            Spacer()
        }
        .padding(.horizontal, DesignTokens.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .paperPage()
        .primaryActionBar {
            if denied {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                } label: {
                    Text(AppCopy.openSettings).frame(maxWidth: .infinity)
                }
                .primaryAction()
            } else {
                Button {
                    guard !requesting else { return }
                    requesting = true
                    Task { @MainActor in
                        defer { requesting = false }
                        finish(await engine.requestMicrophonePermission())
                    }
                } label: {
                    Text(AppCopy.micAllow).frame(maxWidth: .infinity)
                }
                .primaryAction()
                .disabled(requesting)
            }
        }
        // Back from Settings with the microphone now on: carry on without another tap.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, denied, !requesting else { return }
            requesting = true
            Task { @MainActor in
                defer { requesting = false }
                finish(await engine.microphonePermission())
            }
        }
    }

    private func finish(_ permission: MicrophonePermission) {
        guard permission != .denied else {
            denied = true
            return
        }
        Task { await prefetch.run() }   // never blocks the UI
        onDone(permission)
    }
}
