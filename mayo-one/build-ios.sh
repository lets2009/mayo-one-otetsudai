#!/bin/bash
# mayo one おてつだい（iOS 版）を作る。まずは署名なし（--no-codesign）でビルドが通るかを見る
set -euo pipefail
P=${MAYO_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}   # このリポジトリの場所
T=${MAYO_TOOLS:?道具の置き場所（Rust・Flutter 3.24.5・vcpkg）を MAYO_TOOLS に入れてください}
export PATH=/usr/sbin:/sbin:$T/flutter-3.24.5/bin:$PATH
export RUSTUP_HOME=$T/rust/rustup CARGO_HOME=$T/rust/cargo; . $CARGO_HOME/env
export RUSTUP_TOOLCHAIN=1.75
export VCPKG_ROOT=$T/vcpkg-rustdesk
export PUB_CACHE=${PUB_CACHE:-$HOME/.pub-cache}
cd $P

# 1) Rust 部分（静的ライブラリ）
cargo build --locked --features flutter,hwcodec --release --target aarch64-apple-ios --lib
# 2) ブリッジのヘッダー（Android の手順で macos 側に作ったものを写す）
cp flutter/macos/Runner/bridge_generated.h flutter/ios/Runner/bridge_generated.h
# 3) RustDesk が Flutter 3.24 に当てている修正（当たっていなければ当てる）
( cd $T/flutter-3.24.5 && git apply --check $P/rustdesk/.github/patches/flutter_3.24.4_dropdown_menu_enableFilter.diff 2>/dev/null \
    && git apply $P/rustdesk/.github/patches/flutter_3.24.4_dropdown_menu_enableFilter.diff || true )
# 4) 書き出し
(cd flutter && flutter build ipa --release ${CODESIGN:---no-codesign})
ls -la flutter/build/ios/archive 2>/dev/null || true
