# MacPad handoff

Updated 2026-12-16. Branch `main`, remote `origin` → `https://github.com/Foscoe63/MacPad.git`. Everything below is committed locally on `main` (not pushed).

## Where things stand

MacPad is a native macOS (SwiftUI + AppKit) text editor for macOS 26+ / Swift 6. The Kanban board is gone — it was removed in the "Big Update" commit `cbdf3c4`, but the old root `README.md` still advertised it (now rewritten). See `README.md` for the feature list and keyboard shortcuts.

Last commits:

| Commit | What |
|---|---|
| `e43162a` | Root `Package.swift` turned into a minimal empty manifest (IDE support only) — removes the `swift build` warnings about invalid custom paths for FindReplace / SyntaxHighlighting / Autocomplete |
| `ed95594` | Dark mode paste fix: pasted rich text carrying hard-black foreground colors is recolored white in dark mode (`CocoaTextView.swift`, `textDidChange` rich-text branch ~line 1366). Only `mpIsHardBlack` colors are replaced; all other colors are preserved |

## Build

The real project is the nested one. Both of these succeed (`** BUILD SUCCEEDED **`, verified 2026-12-16):

```bash
# from the repository root
xcodebuild -project MacPad/MacPad/MacPad.xcodeproj -scheme MacPad -configuration Debug build
```

- Sources live in `MacPad/MacPad/MacPad/` (`AppDelegate.swift`, `ContentView.swift`, `Models/`, `Services/`, `Shared/`, `UI/`).
- The build is a `fileSystemSynchronizedGroups` project (no file list to maintain): new `.swift` files under `MacPad/MacPad/MacPad/` are picked up automatically.
- `swift build` at the repo root compiles nothing (empty manifest) — it is only there so IDEs stop complaining.
- Deployment target `MACOSX_DEPLOYMENT_TARGET = 26.0`, `SWIFT_VERSION = 6.0`, bundle id `Foscoe.MacPad`.

## Known issues / quirks

1. **Root `MacPad.xcodeproj` is broken.** Running `xcodebuild -project MacPad.xcodeproj -scheme MacPad build` fails with:
   `invalid custom path 'Sources/FindReplace' for target 'FindReplace'` (same for `Sources/Autocomplete`, `Sources/SyntaxHighlighting`).
   It is a mirror/older copy of the nested project and references package copies whose `Sources/…` folders do not exist. Use `MacPad/MacPad/MacPad.xcodeproj` instead. (The root `Package.swift` fix does not affect this — it's an Xcode project issue, not SwiftPM.)
2. **Duplicated trees.** Local packages exist in several places: `Packages/`, `MacPad/MacPad/Packages/`, and `MacPad.xcodeproj/Packages/`. Several copies are incomplete (`Packages/FindReplace` has no `Sources`, `Packages/CodeLinter` is an empty folder). Clean this up carefully before touching project references.
3. **Packages are not actually imported by the app.** The app target has `packageProductDependencies = ()` and no `import FindReplace` / `SyntaxHighlighting` / etc. The working functionality lives inline in `MacPad/MacPad/MacPad/Services/` (`Autocomplete.swift`, `CodeLinter.swift`, `FindReplace.swift`, `SyntaxHighlighting.swift`, `ThemeManager.swift`, `Workspace.swift`). The `Packages/*` manifests are leftovers.
4. **No tests exist.** `MacPadTests` and `MacPadUITests` targets have empty `Sources` build phases and there are no test source files; `swift test` runs nothing. Add test files + a `.gitignore` (`xcuserstate`, `.DS_Store`, `.build/`) when convenient. Currently `.DS_Store` and `.build/` are tracked, and `.codegraph/` is untracked.
5. **Nested READMEs are outdated** — `MacPad/MacPad/README.md` and `MacPad/MacPad/MacPad/Support/README.md` are the legacy "NewText" docs (macOS 15, old paths). The root `README.md` is the authoritative one now.
6. **Rich text persistence is partial** (noted in Preferences): only plain text is persisted across restarts; HTML/RTF reopen through the HTML/RTF load path in `AppState` (`loadRichIfAvailable`), which has dark-mode color correction logic.

## Recent editor fixes (context for the next session)

- **Dark mode paste** (`ed95594`): in `UI/Editor/CocoaTextView.swift`, `Coordinator.textDidChange` now also runs a dark-mode pass over `textStorage` in rich-text mode and replaces hard-black foreground colors with white. Plain-text mode already forced `textColor` / typing attributes to white on dark backgrounds.
- **Selection clearing** (see `.agent/text-selection-fix.md`): syntax highlighting is skipped while there is an active selection (`applySyntaxHighlighting`, ~line 1161) and re-applied in `textViewDidChangeSelection` when the selection is cleared (~line 1438), because changing text-storage attributes clears the AppKit selection.

## Not verified by hand

The build is green, but the running app has not been exercised in this session for the dark-mode paste fix. Quick manual check: in Dark appearance, copy formatted black text from a light-mode document (e.g. TextEdit or a web page), paste into a rich-text MacPad document, confirm it is readable; also confirm user-chosen colors and syntax highlighting are unchanged.

## Next steps (suggested)

1. Try the app in both plain and rich mode in Light and Dark to confirm paste behavior.
2. Fix or delete the root `MacPad.xcodeproj` (it only causes the `invalid custom path` errors) and the duplicate `Packages/` trees; add a `.gitignore` and untrack build noise.
3. Replace the stale nested READMEs or point them at the root `README.md`.
