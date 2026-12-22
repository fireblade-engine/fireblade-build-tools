# Fireblade Editor Support Tool

[![license](https://img.shields.io/badge/license-MIT-brightgreen.svg)](LICENSE)
[![dependency](https://github.com/fireblade-engine/fireblade-editor-support-tool/actions/workflows/dependency.yml/badge.svg)](https://github.com/fireblade-engine/fireblade-editor-support-tool/actions/workflows/dependency.yml)
[![lint](https://github.com/fireblade-engine/fireblade-editor-support-tool/actions/workflows/lint.yml/badge.svg)](https://github.com/fireblade-engine/fireblade-editor-support-tool/actions/workflows/lint.yml)

A command line tool that generates editor descriptions for the components and composites of a game, and the list of its components. It is used by the Fireblade build tool plugins and by the Fireforge editor (Create Widget). Developed and maintained as part of the [Fireblade Game Engine project](https://github.com/fireblade-engine).

The tool lives in a package of its own because it is the only part of Fireblade that compiles [swift-syntax](https://github.com/swiftlang/swift-syntax) from source. The engine downloads it as a precompiled artifact bundle from this repository's releases.

---

## Installation

You normally do not install the tool by hand: the engine downloads the matching release. To use it on its own, download the artifact bundle of your host from the [releases](https://github.com/fireblade-engine/fireblade-editor-support-tool/releases) and unzip it. There is one bundle per host:

| Host | Bundle |
| --- | --- |
| macOS arm64 | `FirebladeEditorSupportTool_Apple.artifactbundle.zip` |
| Linux x86_64 | `FirebladeEditorSupportTool_Linux.artifactbundle.zip` |
| Windows x86_64 | `FirebladeEditorSupportTool_Windows.artifactbundle.zip` |

---

## Usage

```sh
FirebladeEditorSupportTool --help
```

### `generate`

Describes every `@Component` of the game sources and every type of the editor support sources that conforms to `EditorRepresentable` with an empty extension, and writes the result to one Swift file.

```sh
FirebladeEditorSupportTool generate \
  --game-source Sources/Game/Position.swift \
  --editor-support-source Sources/GameEditorSupport/Support.swift \
  --import Game \
  --output Sources/GameEditorSupport/EditorDescriptions.swift
```

| Option | Meaning |
| --- | --- |
| `--game-source <file>` | A Swift source file of the game target. Repeat for every file. |
| `--editor-support-source <file>` | A Swift source file of the editor support target. Repeat for every file. |
| `--game-source-list <file>` | A file listing game source files, one path per line. |
| `--editor-support-source-list <file>` | A file listing editor support source files, one path per line. |
| `--import <module>` | A module the generated file imports. Repeat for every module. |
| `--retroactive` | Write `@retroactive` on the conformances: the described types come from another package. |
| `--output <file>` | The Swift file to write. |

Problems print to standard error as `<file>:<line>:<column>: error: <message>`, the form SwiftPM shows at the game's line. The command then exits non-zero without writing the file.

### `component-list`

Writes the list of every `@Component` of a game target as `componentTypes` on the game type, the one class or struct that inherits `GameApplication` or `ApplicationProviding`. The file is compiled into the game target itself.

```sh
FirebladeEditorSupportTool component-list \
  --game-source Sources/Game/Position.swift \
  --game-source Sources/Game/Game.swift \
  --output Sources/Game/ComponentList.swift
```

| Option | Meaning |
| --- | --- |
| `--game-source <file>` | A Swift source file of the game target. Repeat for every file. |
| `--game-source-list <file>` | A file listing game source files, one path per line. |
| `--output <file>` | The Swift file to write. |

Components under `#if` are listed under the same condition. A component the module cannot name from another file (`private`, `fileprivate`, declared in a function body, generic, or inside a private or generic type) is an error, as is a target without exactly one game type.

### `add-editor-support`

Adds the editor support target, its development product and the editor support plugin to a game's `Package.swift`.

```sh
FirebladeEditorSupportTool add-editor-support --manifest Package.swift --game MyGame
```

The new target is named `<game>EditorSupport`. A manifest that already has them stays as it is. A manifest that does not look like the one `fireforge game new` writes is left untouched: the command names the missing part on standard error and exits non-zero.

---

## Releases

Releases are made by the [shared-actions](https://github.com/fireblade-engine/shared-actions) dependency blueprint (`.github/workflows/dependency.yml`):

* Every pull request is built and tested by the blueprint check.
* A push to `main` runs the release: it builds one executable artifact bundle per host (macOS arm64, Linux x86_64, Windows x86_64) and publishes them as a GitHub release.
* The version is `MAJOR.MINOR` from the `VERSION` file plus a revision added by the blueprint. Raise `VERSION` for a breaking change of the command line.

The `Scripts/compile-*` scripts build the host binaries for the blueprint. Each bundle contains the repository's `LICENSES/` folder with the license texts.

---

## Contributing

This project is maintained by [Christian Treffs](https://github.com/ctreffs) and contributors.

### Prerequisites

* Swift 6.2 or later and Swift Package Manager (SPM)
* [SwiftLint](https://github.com/realm/SwiftLint) (optional, CI lints with `swiftlint lint --strict`)

### Development Workflow

```sh
git clone git@github.com:fireblade-engine/fireblade-editor-support-tool.git
cd fireblade-editor-support-tool
swift build
swift test
swiftlint lint --strict
```

To build the release binary of your host the way CI does:

```sh
FRB_SHARED_ACTIONS=<path to a shared-actions checkout> Scripts/compile-apple.sh   # macOS arm64
Scripts/compile-linux.sh                                                          # Linux x86_64
Scripts/compile-windows.ps1                                                       # Windows x86_64 (PowerShell)
```

The binary lands in `build/FirebladeEditorSupportTool_<Apple|Linux|Windows>/<triple>/`.

---

## License

Licensed under the [MIT License](LICENSE). The license texts of the third-party dependencies ([swift-syntax](https://github.com/swiftlang/swift-syntax), [swift-argument-parser](https://github.com/apple/swift-argument-parser)) are in [LICENSES](LICENSES).

### Complying with the license

The only requirement is to include the license text somewhere in your project or its distribution, for example in an about screen, a credits file or the documentation:

> This product uses the Fireblade Editor Support Tool, available under the following license:
>
> *the text of [LICENSE](LICENSE)*
