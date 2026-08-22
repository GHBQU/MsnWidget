#!/usr/bin/env bash
#
#  MsnWidget —— 无需 Xcode 的命令行构建脚本
#
#  说明：
#  - 使用系统 swiftc 编译 MSWidget 的全部 Swift 源文件，并组装为可启动的 .app 应用包。
#  - 会自动替换 Info.plist 中的构建变量占位符，并对 .app 做 ad-hoc 签名，
#    以确保 macOS 的 LaunchServices 能正常打开（避免「已损坏或不完整」）。
#  - 需要已安装 Xcode 的 Command Line Tools（或完整 Xcode）。
#  - 这是一个备选构建路径；**推荐**直接用 Xcode 打开 MsnWidget.xcodeproj 构建与运行。
#
# 用法：
#   bash build-cli.sh            # 输出到 build-cli/MsnWidget.app
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$SCRIPT_DIR/MsnWidget"
OUT_DIR="$SCRIPT_DIR/build-cli"
APP="$OUT_DIR/MsnWidget.app"
BIN="$APP/Contents/MacOS/MsnWidget"
APP_NAME="MsnWidget"
BUNDLE_ID="com.dsh.MsnWidget"

echo "==> 清理旧产物"
rm -rf "$OUT_DIR"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "==> 收集 Swift 源文件"
SWIFT_FILES=()
while IFS= read -r -d '' f; do
  SWIFT_FILES+=("$f")
done < <(find "$SRC_DIR" -name "*.swift" -print0)

echo "==> 编译并链接（-Onone，首次可能需要几分钟）"
swiftc -target x86_64-apple-macosx13.0 \
  -Onone \
  -module-name MsnWidget \
  -o "$BIN" \
  -framework AppKit -framework SwiftUI \
  "${SWIFT_FILES[@]}"

echo "==> 确保二进制可执行"
chmod +x "$BIN"

echo "==> 写入并解析 Info.plist（替换构建变量占位符）"
cp "$SRC_DIR/Info.plist" "$APP/Contents/Info.plist"
# macOS 的 Info.plist 不支持 $(VAR) 构建变量（那是 Xcode 的机制），这里显式替换成最终值。
plutil -replace CFBundleExecutable      -string "$APP_NAME"  "$APP/Contents/Info.plist"
plutil -replace CFBundleIdentifier     -string "$BUNDLE_ID" "$APP/Contents/Info.plist"
plutil -replace CFBundleName           -string "$APP_NAME"  "$APP/Contents/Info.plist"
plutil -replace CFBundleDisplayName    -string "$APP_NAME"  "$APP/Contents/Info.plist"
plutil -replace CFBundlePackageType    -string "APPL"       "$APP/Contents/Info.plist"
plutil -replace LSMinimumSystemVersion -string "13.0"       "$APP/Contents/Info.plist"

echo "==> 写入 PkgInfo"
printf 'APPL????' > "$APP/Contents/PkgInfo"

echo "==> 对 .app 做 ad-hoc 签名（使其可被 LaunchServices 正常打开）"
codesign --force --deep --sign - "$APP"

echo "==> 完成：$APP"
echo "   运行：open \"$APP\""
