#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
name="Zed Leftbar"
bundle_id="io.github.duanyuanzhe.zed-leftbar"
resources="zed/crates/zed/resources"
release="zed/target/release"
image="Zed-Leftbar-arm64.dmg"
stage=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/zed-leftbar.XXXXXX")
volume="$stage/volume"
app="$volume/$name.app"
bin="$app/Contents/MacOS"
assets="$app/Contents/Resources"
icons="$stage/AppIcon.iconset"
mkdir -p "$bin" "$assets" "$icons" dist

for tool in zed cli; do
    if [[ $(lipo -archs "$release/$tool") != arm64 ]]; then
        echo "Expected an arm64 executable at $release/$tool" >&2
        exit 1
    fi
    install -m 755 "$release/$tool" "$bin/$tool"
    otool -L "$bin/$tool" > "$stage/$tool.libraries"
    if grep -E '^[[:space:]]+/(opt/|usr/local/|Users/|private/)' "$stage/$tool.libraries"; then
        echo "Found a non-system library dependency in $tool" >&2
        exit 1
    fi
done

for license in zed/LICENSE-APACHE zed/LICENSE-GPL zed/assets/licenses.md; do
    test -s "$license"
    cp "$license" "$assets/"
done
cp "$resources/Document.icns" "$assets/"
for size in 16 32 128 256 512; do
    for scale in 1 2; do
        suffix=""
        if [[ $scale == 2 ]]; then suffix="@2x"; fi
        pixels=$((size * scale))
        sips -z "$pixels" "$pixels" "$resources/app-icon-dev@2x.png" \
            --out "$icons/icon_${size}x${size}$suffix.png" >/dev/null
    done
done
iconutil -c icns "$icons" -o "$assets/AppIcon.icns"

python3 - "$app" "$name" "$bundle_id" "$resources" <<'PY'
import plistlib
import re
import sys
from pathlib import Path

app, name, identifier, resources = sys.argv[1:]
manifest = Path("zed/crates/zed/Cargo.toml").read_text()
version = re.search(r'^version = "(\d+\.\d+\.\d+)"$', manifest, re.MULTILINE).group(1)
info = {
    "CFBundleInfoDictionaryVersion": "6.0",
    "CFBundleDevelopmentRegion": "en",
    "CFBundlePackageType": "APPL",
    "CFBundleName": name,
    "CFBundleDisplayName": name,
    "CFBundleIdentifier": identifier,
    "CFBundleExecutable": "zed",
    "CFBundleIconFile": "AppIcon.icns",
    "CFBundleShortVersionString": version,
    "CFBundleVersion": version,
    "LSApplicationCategoryType": "public.app-category.developer-tools",
    "LSMinimumSystemVersion": "12.0",
    "NSHighResolutionCapable": True,
}
for fragment in ("DocumentTypes", "Permissions", "SupportedPlatforms"):
    content = (Path(resources) / "info" / (fragment + ".plist")).read_bytes()
    info.update(plistlib.loads(b"<plist><dict>" + content + b"</dict></plist>"))
if "CFBundleURLTypes" in info or info["CFBundleIdentifier"] != identifier:
    raise SystemExit("Unexpected URL handler or bundle identifier")
with (Path(app) / "Contents/Info.plist").open("wb") as output:
    plistlib.dump(info, output)
PY
plutil -lint "$app/Contents/Info.plist"

# Sign nested executables first, then seal the bundle. No developer certificate is used.
codesign --force --sign - --timestamp=none --identifier "$bundle_id.cli" "$bin/cli"
codesign --force --sign - --timestamp=none --entitlements "$resources/zed.entitlements" "$app"
codesign --verify --strict --deep --verbose=2 "$app"
"$bin/cli" --version
"$bin/zed" --user-data-dir "$stage/smoke" --system-specs

ln -s /Applications "$volume/Applications"
hdiutil create -ov -volname "$name" -srcfolder "$volume" -format UDZO "dist/$image"
(
    cd dist
    hdiutil verify "$image"
    shasum -a 256 "$image" > "$image.sha256"
    shasum -a 256 -c "$image.sha256"
)
