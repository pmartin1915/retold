import SwiftUI

/// The three places in the app (Astra's layout, Perry's pick, 2026-12-28): Home asks, Record starts
/// at once, Library holds everything told so far. Rebuilt after every recording, so it opens on Home.
struct MainTabs: View {
    private enum Page: Hashable { case home, record, library }

    let coordinator: CaptureCoordinator
    @Binding var autoPresentID: UUID?
    @Binding var drafts: [UUID: ConfirmDraft]

    @Environment(AudioPlayback.self) private var playback
    @Environment(\.openURL) private var openURL
    @State private var page = Page.home
    @State private var micBlocked = false

    var body: some View {
        TabView(selection: $page) {
            Tab(AppCopy.homeTab, systemImage: "house", value: Page.home) {
                HomeView(coordinator: coordinator, autoPresentID: $autoPresentID, drafts: $drafts,
                         startRecording: startRecording)
                    .tint(Color("AccentColor"))
            }
            // An action, not a page: choosing it starts a recording and the choice goes back.
            Tab(AppCopy.recordTab, systemImage: "mic", value: Page.record) {
                Rectangle().fill(DesignTokens.canvas).ignoresSafeArea()
            }
            Tab(AppCopy.libraryTitle, systemImage: "books.vertical", value: Page.library) {
                LibraryView()
                    .tint(Color("AccentColor"))
            }
        }
        .tint(DesignTokens.ember)
        .onChange(of: page) { old, new in
            if new == .record {
                page = old
                startRecording()
            } else if old != .record {
                playback.pause()   // what was playing is no longer on screen
            }
        }
        // Here and not on Home: a recording can be asked for from any tab.
        .alert(AppCopy.startFailedTitle, isPresented: Binding(
            get: { coordinator.startFailure != nil },
            set: { if !$0 { coordinator.clearStartFailure() } }
        )) {
            Button(AppCopy.okButton, role: .cancel) {}
        } message: {
            Text(StartFailure.message(for: coordinator.startFailure ?? ""))
        }
        .alert(AppCopy.micBlockedTitle, isPresented: $micBlocked) {
            Button(AppCopy.openSettings) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
            Button(AppCopy.cancelButton, role: .cancel) {}
        } message: {
            Text(AppCopy.micDenied)
        }
    }

    private func startRecording() {
        // Stop playback (deactivating) before the capture starts, while the phase is .idle.
        playback.stop()
        Task { @MainActor in
            await coordinator.startCapture(answering: nil)
            // A denied microphone used to do nothing visible.
            if case .blocked = coordinator.state.phase, coordinator.state.permission == .denied {
                micBlocked = true
            }
        }
    }
}

/// The mark and the name, at the top of Home and the recorder.
struct Wordmark: View {
    var body: some View {
        HStack(spacing: DesignTokens.Spacing.xs) {
            Image("RetoldMark")
                .resizable()
                .scaledToFit()
                .frame(width: 30, height: 30)
                .foregroundStyle(DesignTokens.ember)
                .accessibilityHidden(true)
            Text(AppCopy.homeTitle)
                .font(.title3.bold())
                .fontDesign(DesignTokens.wordsFontDesign)
                .foregroundStyle(DesignTokens.ink)
        }
        .fixedSize()
    }
}
