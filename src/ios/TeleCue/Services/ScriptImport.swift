import Foundation
import TeleCueCore
import UniformTypeIdentifiers

enum ScriptImport {
    /// Markdown is declared as an imported type in the app's Info.plist so the
    /// Files picker offers `.md` and `.markdown` files alongside plain text.
    static let contentTypes: [UTType] = [
        .plainText,
        UTType(importedAs: "net.daringfireball.markdown", conformingTo: .plainText)
    ]
}
