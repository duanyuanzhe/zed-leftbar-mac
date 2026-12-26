#!/bin/bash
set -euo pipefail
cd zed
features=cli/no-bundled-uninstall
if ! xcrun metal --version >/dev/null 2>&1 || ! xcrun --find metallib >/dev/null; then
    features="$features,gpui_platform/runtime_shaders"
fi
df -h .
cargo build --locked --release -p zed --bin zed -p cli --bin cli --features "$features"
df -h .
