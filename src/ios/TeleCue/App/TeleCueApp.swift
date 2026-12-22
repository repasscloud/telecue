import SwiftUI
import TeleCueCore

@main
struct TeleCueApp: App {
    @State private var model = Self.makeModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            EditorScreen(model: model)
        }
        .onChange(of: scenePhase) { _, phase in
            // iOS can end a background app without warning.
            if phase != .active {
                model.saveDraft()
            }
        }
    }

    private static func makeModel() -> TeleCueModel {
        let draftStore = ScriptDraftStore()
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-TeleCueResetDraft") {
            draftStore.clear()
        }
        #endif
        return TeleCueModel(draftStore: draftStore)
    }
}
