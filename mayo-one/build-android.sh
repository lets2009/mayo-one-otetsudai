#!/bin/bash
# mayo one おてつだい（RustDesk 1.5.3 を元にした Android 版）を作る。いまは arm64 だけ
# 使う道具：Rust 1.75・cargo-ndk 3.1.2・Flutter 3.24.5・NDK r28c・vcpkg（RustDesk 指定の版）
set -euo pipefail
P=${MAYO_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}   # このリポジトリの場所
T=${MAYO_TOOLS:?道具の置き場所（Rust・Flutter 3.24.5・vcpkg）を MAYO_TOOLS に入れてください}
export PATH=/usr/sbin:/sbin:$T/flutter-3.24.5/bin:$PATH
export RUSTUP_HOME=$T/rust/rustup CARGO_HOME=$T/rust/cargo; . $CARGO_HOME/env
export RUSTUP_TOOLCHAIN=1.75
export ANDROID_HOME=${ANDROID_HOME:?} ANDROID_NDK_HOME=${ANDROID_NDK_HOME:-$ANDROID_HOME/ndk/28.2.13676358}
export JAVA_HOME=${JAVA_HOME:?}
export VCPKG_ROOT=$T/vcpkg-rustdesk
export PUB_CACHE=${PUB_CACHE:-$HOME/.pub-cache}
cd $P

# 1) Rust と Flutter をつなぐコード（ブリッジ）を作る
command -v cargo-expand >/dev/null || cargo install cargo-expand --version 1.0.95 --locked
command -v flutter_rust_bridge_codegen >/dev/null || cargo install flutter_rust_bridge_codegen --version 1.80.1 --features uuid --locked
(cd flutter && flutter pub get)
if [ ! -f flutter/lib/generated_bridge.dart ]; then
  LLVM=$(xcrun --find clang | sed 's#/bin/clang##')
  flutter_rust_bridge_codegen --rust-input ./src/flutter_ffi.rs --dart-output ./flutter/lib/generated_bridge.dart \
    --c-output ./flutter/macos/Runner/bridge_generated.h --llvm-path "$LLVM"
fi

# 2) Rust 部分（librustdesk.so）を arm64 向けに
# Mac でビルドするとき、bindgen に NDK のヘッダーの場所を教える（無いと stdlib.h が見つからない）
SYSROOT=$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/darwin-x86_64/sysroot
export BINDGEN_EXTRA_CLANG_ARGS_aarch64_linux_android="--sysroot=$SYSROOT -I$SYSROOT/usr/include/aarch64-linux-android"
# 暗号化の部品（libsodium）は自動で作られるが、Mac 標準の ar でまとめると中身が空になる。
# NDK の llvm-ar を使わせる（Mac 用のビルドにも使えるので両方に効かせてよい）
export AR=$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/darwin-x86_64/bin/llvm-ar
export RANLIB=$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/darwin-x86_64/bin/llvm-ranlib
cargo ndk --platform 21 --target aarch64-linux-android build --locked --release --features flutter,hwcodec
J=flutter/android/app/src/main/jniLibs/arm64-v8a; mkdir -p $J
# 足りない部品があっても .so はできてしまうので、暗号化の関数が中に入っているか確かめる
NM=$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/darwin-x86_64/bin/llvm-nm
if $NM -D --undefined-only target/aarch64-linux-android/release/liblibrustdesk.so | grep -q -E ' (crypto_|sodium_)'; then
  echo "librustdesk.so に libsodium が入っていない" >&2; exit 1
fi
cp target/aarch64-linux-android/release/liblibrustdesk.so $J/librustdesk.so
cp $ANDROID_NDK_HOME/toolchains/llvm/prebuilt/darwin-x86_64/sysroot/usr/lib/aarch64-linux-android/libc++_shared.so $J/

# 3) APK（いまはテスト用の鍵で署名）
sed -i '' "s/org.gradle.jvmargs=-Xmx1024M/org.gradle.jvmargs=-Xmx2g/g" flutter/android/gradle.properties
sed -i '' "s/signingConfigs.release/signingConfigs.debug/g" flutter/android/app/build.gradle
(cd flutter && flutter build apk --release --target-platform android-arm64 --split-per-abi)
mkdir -p $P/out
cp flutter/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk $P/out/mayo-one-otetsudai-$(date +%Y%m%d_%H%M)-arm64.apk
ls -la $P/out
