# mayo one おてつだい — 家族側のスマホアプリ

[mayo one](https://github.com/lets2009/mayo-one)（子どもや高齢の方が迷わないパソコン用 OS）の「こまったとき → 家族に 画面を 見てもらう」で、
家族がスマホからパソコンの画面を見て手伝うためのアプリです。**RustDesk 1.5.3 を元にしています（AGPL-3.0）。**

## RustDesk からの変更
- 名前・パッケージ名（`jp.mileagetechno.mayoone.otetsudai`）・犬のアイコン・色（紺と薄紫）
- 最初の画面を「パソコンの番号を入れて つなぐ」だけに（履歴などのタブ・チャット・画面共有のタブは出さない）
- **QR コードで つなぐ**：mayo one の画面に出る QR（`mayoone:<番号>:<合言葉>`）を読むと、番号と合言葉でそのままつなぐ（`flutter/lib/mobile/pages/mayo_one_scan_page.dart`）
- 中継サーバーと公開鍵を mayo one 用に固定（`libs/hbb_common/src/config.rs` の `RENDEZVOUS_SERVERS`・`RS_PUB_KEY`）
  - **フォークして使うときは、ここを自分の中継サーバー（RustDesk Server OSS）に変えてください**
- 版番号 0.1.0

## 作り方（Apple シリコンの Mac で確かめた手順）
道具：Rust 1.75（rustfmt も）・cargo-ndk 3.1.2・Flutter 3.24.5・Android NDK r28c・vcpkg（RustDesk の CI が指定する版）・Xcode。
```
export MAYO_TOOLS=<道具の置き場所> ANDROID_HOME=<Android SDK> JAVA_HOME=<JDK>
mayo-one/build-android.sh     # out/ に arm64 の APK
mayo-one/build-ios.sh         # 署名なしで ipa の手前まで（署名は Xcode か xcodebuild で）
```
Mac でビルドするときの落とし穴：
- Homebrew の `nasm` `pkgconf` `autoconf` `autoconf-archive` `automake` `libtool` が要る
- Flutter 3.24.5 の Android 用 gen_snapshot は Intel 版だけ → **Rosetta 2 が要る**
- bindgen が NDK のヘッダーを見つけられない → `BINDGEN_EXTRA_CLANG_ARGS_aarch64_linux_android` に sysroot を渡す（手順書に入れてある）
- **libsodium が空になる**：Mac 標準の `ar` でまとめると中身が空になり、スマホで起動すると落ちる。`AR`/`RANLIB` に NDK の llvm-ar を使う（手順書に入れてある）。ビルド後に llvm-nm で `crypto_` の関数が入っているか確かめる
- vcpkg は、別の向け（Android と iOS）を同じ置き場所に入れると、もう一方を片付けてしまう。置き場所を分ける

## ライセンス
- ソースコード全体：**AGPL-3.0**（[LICENCE](../LICENCE)）。元の RustDesk の著作権表示はそのまま
- 「mayo one」の名前・犬のロゴとキャラクターは Mileage Techno の商標・著作物です。AGPL はソースコードの利用を許すもので、名前とロゴの使用は許しません。フォークして配るときは、名前とアイコンを差し替えてください

作った人：Mileage Techno
