#!/usr/bin/env bash
# Build the dependency-free launcher for emulator testing when Maven is throttled.
set -euo pipefail

output=${1:?Pass an absolute output APK path}
sdk=${ANDROID_HOME:?Android SDK is required}
platform="$sdk/platforms/android-35/android.jar"
tools="$sdk/build-tools/34.0.0"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
source_dir=launcher/app/src/main

if grep -Eq '^[[:space:]]*dependencies[[:space:]]*\{' launcher/app/build.gradle; then
    echo 'The SDK smoke build supports only the dependency-free launcher.' >&2
    exit 1
fi

mkdir -p "$work/generated" "$work/classes" "$work/dex"
# Gradle normally supplies the namespace when linking the manifest.
sed 's/<manifest xmlns:android=/<manifest package="dev.odindeck.launcher" xmlns:android=/' \
    "$source_dir/AndroidManifest.xml" > "$work/AndroidManifest.xml"
"$tools/aapt2" compile --dir "$source_dir/res" -o "$work/resources.zip"
"$tools/aapt2" link -I "$platform" --manifest "$work/AndroidManifest.xml" \
    --min-sdk-version 26 --target-sdk-version 34 --java "$work/generated" \
    -o "$work/resources.apk" "$work/resources.zip"
javac --release 17 -cp "$platform" -d "$work/classes" \
    "$work/generated/dev/odindeck/launcher/R.java" \
    "$source_dir/java/dev/odindeck/launcher/"*.java
jar -cf "$work/classes.jar" -C "$work/classes" .
"$tools/d8" --min-api 26 --lib "$platform" --output "$work/dex" "$work/classes.jar"
(cd "$work/dex" && zip -q -0 "$work/resources.apk" classes.dex)
"$tools/zipalign" -f -p 4 "$work/resources.apk" "$work/aligned.apk"
keytool -genkeypair -keystore "$work/test.p12" -storetype PKCS12 \
    -storepass sdk-smoke -alias smoke -keyalg RSA -keysize 2048 -validity 2 \
    -dname 'CN=Ephemeral SDK Smoke Test' >/dev/null 2>&1
mkdir -p "$(dirname "$output")"
"$tools/apksigner" sign --ks "$work/test.p12" --ks-pass pass:sdk-smoke \
    --out "$output" "$work/aligned.apk"
