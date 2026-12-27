import Foundation
import Combine

class Document: Identifiable, ObservableObject {
    let id = UUID()
    
    @Published var name: String
    @Published var content: String = ""
    @Published var path: URL?
    @Published var syntaxMode: SyntaxMode
    // How the file on disk is encoded, so that saving keeps it that way.
    @Published var textEncoding: String.Encoding = .utf8
    @Published var hasBOM: Bool = false
    var encoding: String { DocumentIO.name(of: textEncoding) }
    @Published var cursorPosition: Int = 0
    @Published var cursorLine: Int = 1
    @Published var cursorColumn: Int = 1
    @Published var isModified: Bool = false
    @Published var modificationDate: Date?
    // Transient rich text content for runtime display (not persisted)
    @Published var attributedContent: NSAttributedString?
    
    init(name: String = "Untitled", content: String = "", path: URL? = nil, syntaxMode: SyntaxMode = .swift, attributedContent: NSAttributedString? = nil) {
        self.name = name
        self.content = content
        self.path = path
        self.syntaxMode = syntaxMode
        self.attributedContent = attributedContent
        
        // Set name from file if available
        if let path = path {
            self.name = path.lastPathComponent
            // Detect syntax mode from extension
            if let detectedMode = SyntaxMode.from(path: path) {
                self.syntaxMode = detectedMode
            }
        }
    }
    
}

extension SyntaxMode {
    static func from(path: URL) -> SyntaxMode? {
        let ext = path.pathExtension.lowercased()
        
        // Check for custom syntax modes first
        if CustomSyntaxModeManager.shared.customModeForExtension(ext) != nil {
            // Custom mode exists - return nil so Document defaults to .swift
            // The actual highlighting will use the custom mode patterns via fileExtension
            return nil
        }
        
        switch ext {
        case "swift":
            return .swift
        case "py", "python":
            return .python
        case "js", "jsx":
            return .javascript
        case "json":
            return .json
        case "html", "htm":
            return .html
        case "css":
            return .css
        case "ts", "tsx":
            return .typescript
        case "md", "markdown", "mdown", "mkd":
            return .markdown
        case "yaml", "yml":
            return .yaml
        case "xml", "xsd", "xsl", "xslt":
            return .xml
        case "sh", "bash", "zsh", "fish", "csh", "ksh":
            return .shell
        default:
            // No built-in mode matched
            return nil
        }
    }
}
