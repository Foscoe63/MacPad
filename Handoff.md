# MacPad handoff

Updated 2026-12-27. Branch `main`, remote `origin` → `https://github.com/Foscoe63/MacPad.git`. Code through `32840d4` is committed and pushed.

## Where things stand

MacPad is a native macOS (SwiftUI + AppKit) text editor for macOS 26+ / Swift 6. See `README.md` for features and shortcuts (it overstates some of them: see "Not connected" below).

| Commit | What |
|---|---|
| `32840d4` | Syntax highlighting rewired to `Services/SyntaxHighlighter.swift`; works on open and while typing |
| `15f6401` | Viewing rich text no longer overwrites its colors |
| `55cef9d` | Saves write the right document; non-UTF-8 files keep their content and encoding |

Rich text files saved by builds older than `15f6401` may have lost their colors. The fix cannot restore them.

## Build

```bash
xcodebuild -project MacPad/MacPad/MacPad.xcodeproj -scheme MacPad -configuration Debug build
```

- Succeeds as of 2026-12-27.
- Sources are in `MacPad/MacPad/MacPad/`. The project uses synchronized groups, so new `.swift` files there are picked up automatically.
- `swift build` at the repo root compiles nothing (empty manifest, for IDEs only).

## Rules to keep when editing the editor

- **Display colors never go into the text storage.** Syntax colors, Dark mode's white text, lint underlines, bracket matches and search highlights are temporary layout attributes. Anything written to the storage gets saved into the user's file.
- **Never set `textColor` on a rich text view.** It recolors the whole document.
- **Save from the `Document`, not from a text view.** All open and save paths go through `Services/DocumentIO.swift` and `AppState`.
- **Never open a tab for a file that could not be read.** Saving it would replace the file.
- `updateNSView` must keep `context.coordinator.parent` current.

## Not connected

- Settings that are stored but never read: auto-save, soft tabs, tab width, highlight intensity, autocomplete, restore workspace.
- `AutocompleteEngine` and `FindReplaceService` are never used.
- Syntax themes cannot be chosen: nothing calls `ThemeManager.setTheme`. The default is Xcode Light, or Xcode Dark in Dark mode.
- Possibly unused views: `PreferenceSheet`, `WorkspaceTreeView`, `SyntaxHighlighterView`, `ToolbarCustomizerView`.

## Known limits

- Quoted strings are colored within one line only, so multi-line strings (such as Python `"""`) are not fully colored.
- Above 100,000 characters an edit repaints only nearby text, so a very long block comment can be colored wrong until reopened.
- Saving HTML or RTF goes through `NSAttributedString`, which can reformat the original markup.
- Session restore keeps rich text as RTF.

## Repository quirks

- The root `MacPad.xcodeproj` is broken (`invalid custom path 'Sources/…'`). Use the nested project.
- Local packages are duplicated in `Packages/`, `MacPad/MacPad/Packages/` and `MacPad.xcodeproj/Packages/`. The app imports none of them.
- `MacPad/MacPad/README.md` and `MacPad/MacPad/MacPad/Support/README.md` are old "NewText" docs.
- `.agent/text-selection-fix.md` describes the old highlighter and no longer applies.
- `UserInterfaceState.xcuserstate` is tracked and shows as modified after using Xcode.

## Testing

The repository has no tests. The fixes above were checked with temporary harnesses that were not committed, and have **not** been checked by eye in the running app.

Quick manual check, in Light and Dark:

1. Open a rich text file with colored text: colors stay, and the tab is not marked modified.
2. Open a code file and type: highlighting follows.
3. Edit two rich text tabs and use Save All: each file has its own text.
4. Switch between Plain and Rich text with a file open, type, save and reopen.

## Next steps (suggested)

1. Run the manual check above.
2. Add real tests for `DocumentIO`, session restore and the editor's color handling.
3. Connect or remove the unused settings.
4. Delete the root `MacPad.xcodeproj` and the duplicate `Packages/` trees, and replace the old READMEs.
