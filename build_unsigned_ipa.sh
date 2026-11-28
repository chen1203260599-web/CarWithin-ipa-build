#!/bin/bash
# 在 macOS 上构建未签名 IPA（与 .github/workflows/build-ipa.yml 逻辑一致）
set -euo pipefail

SCHEME=${SCHEME:-TDSCarKit}
BUNDLE_ID=${BUNDLE_ID:-com.hanlinzhou.CarWithinPanda}
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT"

for f in certificate.p7b leaf.cer private.x963; do
  [ -f "App/BundledIdentity/$f" ] || { echo "缺少 App/BundledIdentity/$f"; exit 1; }
done

python3 Tools/generate_project.py

xcodebuild -project TDSCarKit.xcodeproj -scheme "$SCHEME" \
  -configuration Release -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build/ci \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=NO \
  build

APP=$(find build/ci/Build/Products/Release-iphoneos -maxdepth 1 -name '*.app' | head -n1)
[ -n "$APP" ] || { echo "未找到 .app"; exit 1; }

rm -rf out && mkdir -p out/Payload
cp -R "$APP" out/Payload/
cp -R "$APP" out/   # 方便直接看包内容
(cd out && zip -qry CarWithin-unsigned.ipa Payload)

echo "完成：$ROOT/out/CarWithin-unsigned.ipa"
ls -lh out/CarWithin-unsigned.ipa

# 可选：伪签名（越狱机用 ldid；TrollStore 安装可跳过这步）
if command -v ldid >/dev/null 2>&1; then
  ldid -S out/CarWithin-unsigned.ipa && echo "已用 ldid 伪签名"
else
  echo "未安装 ldid，跳过伪签名（TrollStore / 自签工具可直接装未签名 IPA）"
fi
