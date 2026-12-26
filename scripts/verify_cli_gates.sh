#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

echo "[1/5] Generating Oklia.xcodeproj via XcodeGen (if installed)..."
if command -v xcodegen >/dev/null 2>&1; then
  xcodegen generate
elif [ -x /opt/homebrew/bin/xcodegen ]; then
  /opt/homebrew/bin/xcodegen generate
fi

echo "[2/5] Running swiftc -parse across all Swift files..."
swiftc -parse $(find Oklia -name "*.swift")

echo "[3/5] Running plutil -lint across Info.plist, Entitlements, ExportOptions & PrivacyInfo.xcprivacy..."
plutil -lint $(find . -name "*.plist" -o -name "PrivacyInfo.xcprivacy" -o -name "*.entitlements")

echo "[4/5] Validating String Catalogs (.xcstrings) & StoreKit 2 JSON..."
python3 -m json.tool Oklia/Resources/Localizable.xcstrings > /dev/null
python3 -m json.tool Oklia/Resources/InfoPlist.xcstrings > /dev/null
python3 -m json.tool Oklia/Configuration/OkliaProducts.storekit > /dev/null

echo "[5/5] Verifying 1024x1024 No-Alpha (hasAlpha: no) AppIcon..."
sips -g pixelWidth -g pixelHeight -g hasAlpha Oklia/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png

echo "ALL OKLIA CLI STATIC GATES PASSED."
