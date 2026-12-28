import SwiftData
import SwiftUI

enum SettingsKeys {
    static let suggestionsOn = "retold.suggestionsOn"
    /// Perry 2026-11-12: the on-device model's period/people/place picks were poor, so 1.1.0 ships
    /// with suggestions off unless the user turns them on in Settings. Applies only where the user
    /// has never touched the toggle (AppStorage writes nothing until it changes).
    static let suggestionsOnDefault = false
}

struct SettingsView: View {
    let files: CaptureFiles

    @AppStorage(SettingsKeys.suggestionsOn) private var suggestionsOn = SettingsKeys.suggestionsOnDefault
    @AppStorage(PageColor.key) private var pageColor = PageColor.cream
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    private enum ExportState {
        case idle
        case preparing
        case ready(URL)
        case failed
    }

    @State private var exportState = ExportState.idle

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Toggle(AppCopy.suggestionsToggle, isOn: $suggestionsOn)
                        Text(AppCopy.suggestionsFootnote)
                            .font(.footnote)
                            .foregroundStyle(DesignTokens.soft)
                    }
                    Section {
                        switch exportState {
                        case .idle, .failed:
                            Button(AppCopy.exportButton) {
                                startExport()
                            }
                        case .preparing:
                            HStack {
                                ProgressView()
                                Text(AppCopy.preparingExport)
                            }
                        case .ready(let url):
                            ShareLink(item: url) {
                                Text(AppCopy.shareExport)
                            }
                        }
                        if case .failed = exportState {
                            Text(AppCopy.exportFailed)
                                .font(.footnote)
                                .foregroundStyle(DesignTokens.soft)
                        }
                        Text(AppCopy.exportNote)
                            .font(.footnote)
                            .foregroundStyle(DesignTokens.soft)
                    }
                    Section {
                        Picker(AppCopy.pageColorTitle, selection: $pageColor) {
                            ForEach(PageColor.allCases) { Text($0.name).tag($0) }
                        }
                        Text(AppCopy.pageColorFootnote)
                            .font(.footnote)
                            .foregroundStyle(DesignTokens.soft)
                    }
                    BetterTranscriptsSection()
                    // Debug and TestFlight builds only (listening hardening); renders nothing otherwise.
                    ListenSelfTestRow()
                }
                .paperRows()
            }
            .paperPage()
            .navigationTitle(AppCopy.settingsTitle)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppCopy.doneButton) { dismiss() }
                }
            }
        }
    }

    /// Builds the manifest on the main actor, then zips off it. Export is never gated.
    /// SwiftData models are not Sendable, so the fetch stays on the main actor; yielding first lets
    /// the "preparing" state paint before a large library blocks the thread.
    private func startExport() {
        exportState = .preparing
        Task { @MainActor in
            await Task.yield()
            runExport()
        }
    }

    private func runExport() {
        let manifest: ExportManifest
        do {
            let periods = try modelContext.fetch(FetchDescriptor<Period>())
            let episodes = try modelContext.fetch(FetchDescriptor<Episode>())
            let captures = try modelContext.fetch(FetchDescriptor<Capture>())
            let questions = try modelContext.fetch(FetchDescriptor<Question>())
            let library = ExportLibrary(
                periods: periods, episodes: episodes, captures: captures, questions: questions)
            manifest = ExportManifest.build(library, exportedAt: Date(), timeZone: .current)
        } catch {
            exportState = .failed
            return
        }
        let audioDirectory = files.audioDirectory
        let workDirectory = ExportArchiver.defaultWorkDirectory
        let name = ExportArchiver.exportName(at: Date())
        Task { @MainActor in
            do {
                let url = try await Task.detached {
                    try ExportArchiver.makeArchive(
                        manifest, audioDirectory: audioDirectory, workDirectory: workDirectory, name: name)
                }.value
                exportState = .ready(url)
            } catch {
                exportState = .failed
            }
        }
    }
}
