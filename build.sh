#!/bin/bash
set -euo pipefail
[[ "$(uname -m)" == arm64 && "$(uname -s)" == Darwin ]]
df -h .
xcodebuild -version
sdk=$(xcrun --sdk macosx --show-sdk-version)
[[ "${sdk%%.*}" -ge 26 ]]
cmake --version
upstream=3b41dc26161f439597e42a189131869c46775d8c
git clone --quiet --depth=1 --branch=v1.33.0 https://github.com/zed-industries/zed.git zed
[[ "$(git -C zed rev-parse HEAD)" == "$upstream" ]]
git -C zed apply --check ../layout.patch
git -C zed apply ../layout.patch
python3 customize.py
git -C zed diff --check
rustup toolchain install "$RUSTUP_TOOLCHAIN" --profile minimal --no-self-update
rustc -Vv
cd zed
tools=$(mktemp -d)
curl -fsSL --retry 4 -o "$tools/about.tar.gz" https://github.com/EmbarkStudios/cargo-about/releases/download/0.8.2/cargo-about-0.8.2-aarch64-apple-darwin.tar.gz
echo "b6f84a64e8be177b7ae61251388cee50349cfb195acb493b37d036a2525f4dd0  $tools/about.tar.gz" | shasum -a 256 -c -
tar -xzf "$tools/about.tar.gz" -C "$tools"
export PATH="$(dirname "$(find "$tools" -type f -name cargo-about -print -quit)"):$PATH"
cargo about --version
ALLOW_MISSING_LICENSES=1 script/generate-licenses
test -s assets/licenses.md
features=cli/no-bundled-uninstall
if ! xcrun metal --version >/dev/null 2>&1 || ! xcrun --find metallib >/dev/null; then
    features="$features,gpui_platform/runtime_shaders"
fi
df -h .
cargo build --locked --release -p zed --bin zed -p cli --bin cli --features "$features"
df -h .
