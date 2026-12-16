# MacPad

MacPad is a native macOS text editor built with SwiftUI and AppKit, inspired by Notepad++ / NotepadNext. It provides multi-tab editing, syntax highlighting, find & replace, code linting, and workspace file browsing in a single window.

> Note: the Kanban board described in older revisions was removed in the "Big Update" commit. MacPad is now a text editor only.

## Features

### Editor
- **Multi-tab editing** with draggable tabs (`tabs.draggable`) and tab renaming
- **Plain text and rich text modes** (`application.textMode`); opens and saves `.txt`, `.rtf`, and `.html`
- **Syntax highlighting** for Swift, Python, JavaScript, TypeScript, JSON, HTML, CSS, Markdown, YAML, XML, and shell scripts
- **Line numbers gutter**, word wrap, font size, line spacing, tab width, and soft tabs
- **Find & Replace** with regex, case-sensitive, and whole-word options, plus search history
- **Quick Open** (⌘P) and **Go to Line** (⌘G)
- **Go to Definition** via ⌘-click (toggle in Preferences)
- **Code linting** with diagnostics and live underlines (toggle in Preferences)
- **Undo / Redo**, cut / copy / paste, select all

### Appearance
- App themes: System, Light, Dark, Sepia, High Contrast, Graphite, Vibrant Light, Vibrant Dark
- Built-in syntax themes: Xcode Light/Dark, VS Code Light/Dark, Monokai, Solarized Light/Dark, GitHub Light/Dark
- Custom theme JSON files can be bundled and are loaded by `ThemeManager`
- Dark mode fixes: pasted rich text with hard-black foreground colors is recolored for readability; syntax highlighting skips while a selection is active so selections are not cleared

### Workspace & Files
- **File browser sidebar** with workspace tree, mounted volumes (internal, external, network), and multi-criteria sorting (name, type, date, size)
- File browser font (system/monospaced) and size preferences; show/hide hidden files
- **Session restore** for unsaved documents and workspace; optional auto-save interval
- Handles Finder "Open With" and Dock drops via `NSApplicationDelegate`

### Toolbar & Status Bar
- Toolbar: new file, open, cut/copy/paste/select all, search/replace, save, save as, undo/redo, font style, text color (rich text), preferences
- Status bar: line/column, syntax mode, encoding, modification date, character count

## Project Structure

```
MacPad/                              # repository root
├── MacPad.xcodeproj/                # root Xcode project (mirror; currently misconfigured)
├── Package.swift                    # minimal SwiftPM manifest, IDE support only
├── Packages/                        # local package copies (root)
├── MacPad/
│   └── MacPad/
│       ├── MacPad.xcodeproj/        # ACTUAL Xcode project used for builds
│       ├── Packages/                # Autocomplete, CodeLinter, FindReplace, SyntaxHighlighting
│       ├── README.md                # legacy "NewText" readme (outdated)
│       └── MacPad/                  # app sources
│           ├── AppDelegate.swift    # @main app + NSApplicationDelegate
│           ├── ContentView.swift    # main window layout
│           ├── Models/              # Document, SyntaxMode, Theme, SearchResult, CustomSyntaxMode
│           ├── Services/            # Autocomplete, CodeLinter, FindReplace, SyntaxHighlighting, ThemeManager, Workspace
│           ├── Shared/              # Constants, Extensions, AppState, WorkspaceState, SavePanelHelper
│           ├── Support/             # legacy README
│           └── UI/
│               ├── Dialog/          # FindReplaceSheet, GoToLineView, QuickOpenView
│               ├── Editor/          # CocoaTextView, EditorView, TabStripView, TextView
│               ├── Menu/            # FileMenuCommands, EditMenuCommands
│               ├── Modal/           # PreferenceSheet
│               ├── Preferences/     # PreferencesRootView
│               ├── Sidebar/         # FileBrowserView, FileNodeView, WorkspaceTreeView
│               ├── StatusBar/       # StatusBarView
│               └── Toolbar/         # ToolbarView, DraggableToolbarItem, ToolbarCustomizerView
├── .agent/                          # engineering notes (text selection fix)
├── Handoff.md                       # current status, build commands, known issues
└── README.md
```

## Requirements

- macOS 26.0+ deployment target (set in `MacPad/MacPad/MacPad.xcodeproj`)
- Xcode 26+ with the Swift 6 toolchain (`SWIFT_VERSION = 6.0`)
- No third-party dependencies; only Apple frameworks (SwiftUI, AppKit, Foundation, Combine, UniformTypeIdentifiers)

## Build & Run

The real build uses the nested Xcode project:

```bash
cd MacPad/MacPad/MacPad
xcodebuild -project MacPad.xcodeproj -scheme MacPad -configuration Debug build
```

Or from the repository root:

```bash
xcodebuild -project MacPad/MacPad/MacPad.xcodeproj -scheme MacPad -configuration Debug build
```

Then open `MacPad/MacPad/MacPad.xcodeproj` in Xcode and press ⌘R, or locate the built app in DerivedData.

> The root `Package.swift` is a minimal, empty SwiftPM manifest used only so IDEs do not complain; `swift build` at the repository root succeeds but does not build the app. The root `MacPad.xcodeproj` still references invalid package paths and is not usable for builds (see `Handoff.md`).

## Keyboard Shortcuts

| Action | Shortcut |
|---|---|
| New file | ⌘N |
| Open file… | ⌘O |
| Save | ⌘S |
| Save As… | ⇧⌘S |
| Save All | ⌥⌘S |
| Close tab | ⌘W |
| Quick Open… | ⌘P |
| Go to Line… | ⌘G |
| Undo / Redo | ⌘Z / ⇧⌘Z |
| Comment / Uncomment | ⌘/ |
| Indent / Outdent | ⌘] / ⌘[ |
| Duplicate line | ⇧⌘D |
| Delete line | ⇧⌘K |
| Move line up / down | ⌥⌘↑ / ⌥⌘↓ |

## License

This project is available under the MIT license.
