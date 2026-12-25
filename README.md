# Fireblade Build Tools

[![license](https://img.shields.io/badge/license-MIT-brightgreen.svg)](LICENSE)
[![dependency](https://github.com/fireblade-engine/fireblade-build-tools/actions/workflows/dependency.yml/badge.svg)](https://github.com/fireblade-engine/fireblade-build-tools/actions/workflows/dependency.yml)
[![lint](https://github.com/fireblade-engine/fireblade-build-tools/actions/workflows/lint.yml/badge.svg)](https://github.com/fireblade-engine/fireblade-build-tools/actions/workflows/lint.yml)

Two command line tools that read Swift sources at build time, used by the Fireblade build tool plugins:

* **`FirebladeBuildTool`** generates code for the engine and for games, one command per generator. Today these are the list of a module's `@Component` types and the names of a game's scenes. It has nothing to do with the editor.
* **`FirebladeEditorSupportTool`** writes the editor descriptions of components and composites. The Fireforge editor also uses it (Create Widget).

Developed and maintained as part of the [Fireblade Game Engine project](https://github.com/fireblade-engine).

The tools live in a package of their own because they are the only part of Fireblade that compiles [swift-syntax](https://github.com/swiftlang/swift-syntax) from source. The engine downloads each one as a precompiled artifact bundle from this repository's releases.

---

## Installation

You normally do not install the tools by hand: the engine downloads the matching release. To use one on its own, download its artifact bundle for your host from the [releases](https://github.com/fireblade-engine/fireblade-build-tools/releases) and unzip it. There is one bundle per tool and host:

| Host | Bundle |
| --- | --- |
| macOS arm64 | `<Tool>_Apple.artifactbundle.zip` |
| Linux x86_64 | `<Tool>_Linux.artifactbundle.zip` |
| Windows x86_64 | `<Tool>_Windows.artifactbundle.zip` |

---

## `FirebladeBuildTool`

```sh
FirebladeBuildTool --help
```

### `component-list`

Writes a Swift file that declares a static property with every `@Component` type of a module. The file is compiled into the same module, so it can name internal types.

```sh
FirebladeBuildTool component-list --source-list sources.txt --import Fireblade --output ComponentList.swift
```

| Option | Meaning |
| --- | --- |
| `--source-list <file>` | A file listing the Swift source files of the module, one path per line. |
| `--import <module>` | The module that declares `RegistrableComponent`. |
| `--extend <Type.property>` | The static property to declare. Without it, `componentTypes` of every class or struct that inherits `GameApplication`, `Application` or `ApplicationProviding`. |
| `--output <file>` | The Swift file to write. |

Components under `#if` are listed under the same condition. A component the module cannot name from another file (`private`, `fileprivate`, declared in a function body, generic, or inside a private or generic type) is an error, as is a module without exactly one game type when `--extend` is missing.

Problems print to standard error as `<file>:<line>:<column>: error: <message>`, the form SwiftPM shows at the line. The command then exits non-zero without writing the file.

### `scene-names`

Writes a Swift file that gives each scene file of a game a name: `.menu` for `Scenes/Menu.frbscn`, `.levels.one` for `Scenes/Levels/One.frbscn`. The file is compiled into the game, so a name exists exactly when its scene file exists.

```sh
FirebladeBuildTool scene-names --scene-list scenes.txt --reserved file --reserved none --output SceneNames.swift
```

| Option | Meaning |
| --- | --- |
| `--scene-list <file>` | A file listing the scene files as the game saves them, one path per line. The scene files are not opened. |
| `--reserved <name>` | A name that `SceneDescriptor` has already; repeat it for each name. |
| `--output <file>` | The Swift file to write. |

Letters and digits make up the name, every other character separates two words: `Main Menu` and `main-menu` become `mainMenu`, `HUDDemo` becomes `hudDemo`. A file or folder is an error when it has no letter or digit, starts with a digit, gets a name that Swift does not allow after a dot (`self`, `init`) or that is reserved, shares its name with another one in the same folder, or holds a character that not every platform allows in a path. Problems print as for `component-list`, and no file is written.

---

## `FirebladeEditorSupportTool`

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

### `add-editor-support`

Adds the editor support target and its development product to the `Package.swift` of an older game, exactly as a new game has them.

```sh
FirebladeEditorSupportTool add-editor-support --manifest Package.swift --game MyGame --template New/Package.swift
```

| Option | Meaning |
| --- | --- |
| `--manifest <file>` | The game's `Package.swift`, changed in place. |
| `--game <name>` | The name of the game target. |
| `--template <file>` | The `Package.swift` of a new game with the same name. The product `<game>Development` and the target `<game>EditorSupport` are copied from it, each only when the game lacks it. |

A package that the target uses is listed as in the template when the manifest does not list it. A manifest that already has the product and the target stays as it is.

The command names the problem on standard error, exits non-zero and leaves the manifest untouched when the copy would not work in it: a part of the manifest is missing, it lacks a variable that the target uses, or it takes a product of the target from another package.

---

## Releases

Releases are made by the [shared-actions](https://github.com/fireblade-engine/shared-actions) dependency blueprint (`.github/workflows/dependency.yml`):

* Every pull request is built and tested by the blueprint check.
* A push to `main` runs the release: it builds one executable artifact bundle per tool and host (macOS arm64, Linux x86_64, Windows x86_64) and publishes them as a GitHub release.
* The version is `MAJOR.MINOR` from the `VERSION` file plus a revision added by the blueprint. Both tools share it. Raise `VERSION` for a breaking change of a command line.

The `Scripts/compile-*` scripts build the host binaries for the blueprint. Each bundle contains the repository's `LICENSES/` folder with the license texts.

---

## Contributing

This project is maintained by [Christian Treffs](https://github.com/ctreffs) and contributors.

### Prerequisites

* Swift 6.2 or later and Swift Package Manager (SPM)
* [SwiftLint](https://github.com/realm/SwiftLint) (optional, CI lints with `swiftlint lint --strict`)

### Development Workflow

```sh
git clone git@github.com:fireblade-engine/fireblade-build-tools.git
cd fireblade-build-tools
swift build
swift test
swiftlint lint --strict
```

To build the release binaries of your host the way CI does:

```sh
FRB_SHARED_ACTIONS=<path to a shared-actions checkout> Scripts/compile-apple.sh   # macOS arm64
Scripts/compile-linux.sh                                                          # Linux x86_64
Scripts/compile-windows.ps1                                                       # Windows x86_64 (PowerShell)
```

The binaries land in `build/<Tool>_<Apple|Linux|Windows>/<triple>/`.

---

## License

Licensed under the [MIT License](LICENSE). The license texts of the third-party dependencies ([swift-syntax](https://github.com/swiftlang/swift-syntax), [swift-argument-parser](https://github.com/apple/swift-argument-parser)) are in [LICENSES](LICENSES).

### Complying with the license

The only requirement is to include the license text somewhere in your project or its distribution, for example in an about screen, a credits file or the documentation:

> This product uses the Fireblade Build Tools, available under the following license:
>
> *the text of [LICENSE](LICENSE)*
