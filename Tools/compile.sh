#!/bin/bash
set -euo pipefail

compiler="$(xcrun --find swiftc)"
includes="$(dirname "$compiler")/../include/swift"
# Some Command Line Tools upgrades leave two declarations for SwiftBridging.
# Hide the duplicate inside this compiler process only.
if grep -q '^module SwiftBridging ' "$includes/module.modulemap" 2>/dev/null &&
    grep -q '^module SwiftBridging ' "$includes/bridging.modulemap" 2>/dev/null; then
    includes="$(cd "$includes" && pwd -P)"
    mkdir -p .build/compat
    compat="$(cd .build/compat && pwd -P)"
    overlay="$(mktemp "$compat/overlay.XXXXXXXX")"
    : > "$compat/empty.modulemap"
    plutil -create xml1 "$overlay"
    plutil -insert version -integer 0 "$overlay"
    plutil -insert roots -json '[{"type":"file"}]' "$overlay"
    plutil -insert roots.0.name -string "$includes/bridging.modulemap" "$overlay"
    plutil -insert roots.0.external-contents -string "$compat/empty.modulemap" "$overlay"
    plutil -convert json "$overlay"
    set -- -vfsoverlay "$overlay" -Xcc -ivfsoverlay -Xcc "$overlay" "$@"
fi
exec "$compiler" -sdk "$(xcrun --sdk macosx --show-sdk-path)" -swift-version 5 -parse-as-library -target "$(uname -m)-apple-macos14.0" \
    -module-cache-path "$PWD/.build/module-cache" "$@"
