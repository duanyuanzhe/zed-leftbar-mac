# Zed Leftbar for Apple Silicon

Unofficial macOS build of [Zed 1.33.0](https://github.com/zed-industries/zed/tree/3b41dc26161f439597e42a189131869c46775d8c). This repository contains a UI patch and build scripts. Zed is licensed primarily under [GPL-3.0-or-later](https://github.com/zed-industries/zed/blob/3b41dc26161f439597e42a189131869c46775d8c/LICENSE-GPL), with Apache-2.0 components where indicated. The modifications here are GPL-3.0-or-later.

Left-side tool buttons, a Git history shortcut, and a lower Git Graph split when starting from a single populated editor pane. Use **Vertical Panel Buttons** in Settings to turn off the layout. Double Shift opens the file finder in the JetBrains keymap. ⌘1 opens Project, ⌘0 opens Changes, and ⌘9 opens Git Graph.

The app uses its own profile under `~/Library/Application Support/Zed Leftbar`, the system Git, and the development release channel with app updates disabled. Download the DMG and its SHA-256 file from [Releases](../../releases). The bundle is ad hoc signed and has no Apple notarization or official Zed support.

## Source and build

Each release links to the pinned [upstream source archive](https://github.com/zed-industries/zed/archive/3b41dc26161f439597e42a189131869c46775d8c.tar.gz) and the corresponding revision of this repository. See [.github/workflows/mac.yml](.github/workflows/mac.yml) for the toolchain, environment and build steps. In a clean checkout on Apple Silicon with Xcode 26+, CMake, Python 3, Git and rustup, export the workflow's build environment, then run `bash build.sh`, `bash compile.sh` and `bash package.sh`. The build script verifies the upstream revision, applies `layout.patch` and `customize.py`, generates notices and builds the two binaries. The packaging script creates a DMG and checksum in `dist/`.
