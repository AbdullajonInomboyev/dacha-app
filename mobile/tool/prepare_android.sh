#!/usr/bin/env bash
# CI uchun Android loyihasini yaratadi (mobile/ ichida ishga tushiriladi).
# Barqaror imzo: signing/debug.keystore -> ~/.android/debug.keystore, shunda har bir APK
# bir xil kalit bilan imzolanadi va eski ilova ustidan o'rnatiladi.
set -euo pipefail
flutter create --org uz.dachabor --project-name dachabor --platforms android .
git checkout -- lib pubspec.yaml
rm -rf test
mkdir -p ~/.android && cp signing/debug.keystore ~/.android/debug.keystore
M=android/app/src/main/AndroidManifest.xml
sed -i 's#<manifest xmlns:android="http://schemas.android.com/apk/res/android">#&\n    <uses-permission android:name="android.permission.INTERNET"/>#' $M
sed -i 's#android:label="dachabor"#android:label="DachaMee"\n        android:usesCleartextTraffic="true"#' $M
# qo'ng'iroq, Telegram va xarita havolalarini ochish uchun (Android 11+)
sed -i 's#<queries>#&\n        <intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent>\n        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>#' $M
grep -n 'INTERNET\|usesCleartextTraffic\|android:label\|scheme' $M
