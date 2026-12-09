#!/bin/bash
# 在 macOS 上一键构建 iCalc.ipa（未签名）。可选传入自己的签名信息。
set -e

cd "$(dirname "$0")"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "未检测到 xcodegen，先执行: brew install xcodegen"
  exit 1
fi

xcodegen generate

xcodebuild \
  -project iCalc.xcodeproj \
  -scheme iCalc \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP_PATH="build/Build/Products/Release-iphoneos/iCalc.app"
test -d "$APP_PATH"

rm -rf out
mkdir -p out/Payload
cp -R "$APP_PATH" out/Payload/
cd out
zip -qry iCalc-unsigned.ipa Payload

echo "完成: $(pwd)/iCalc-unsigned.ipa"