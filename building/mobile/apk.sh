set -euo pipefail
umask 077
shopt -s nullglob
outputs=(export/release/android/bin/app/build/outputs/apk/release/*.apk)
if [[ "${#outputs[@]}" != 1 ]]; then
    echo "::error::Expected one release APK. Found ${#outputs[@]}."
    printf '%s\n' "${outputs[@]}"
    exit 1
fi
apk="${outputs[0]}"
tools="$ANDROID_HOME/build-tools/37.0.0"
out="$GITHUB_WORKSPACE/result"
mkdir -p "$out"
keydir="$(mktemp -d)"
trap 'rm -rf "$keydir"' EXIT
if [[ -n "${ANDROID_KEYSTORE_BASE64:-}${ANDROID_STORE_PASSWORD:-}${ANDROID_KEY_ALIAS:-}${ANDROID_KEY_PASSWORD:-}" ]]; then
    : "${ANDROID_KEYSTORE_BASE64:?}"
    : "${ANDROID_STORE_PASSWORD:?}" "${ANDROID_KEY_ALIAS:?}" "${ANDROID_KEY_PASSWORD:?}"
    printf '%s' "$ANDROID_KEYSTORE_BASE64" | base64 -d > "$keydir/store"
else
    export ANDROID_STORE_PASSWORD="$(openssl rand -hex 24)"
    export ANDROID_KEY_PASSWORD="$ANDROID_STORE_PASSWORD"
    export ANDROID_KEY_ALIAS=cne-test
    keytool -genkeypair -keystore "$keydir/store" -storetype PKCS12 -storepass:env ANDROID_STORE_PASSWORD -keypass:env ANDROID_KEY_PASSWORD -alias "$ANDROID_KEY_ALIAS" -dname "CN=CNE Test Build" -keyalg RSA -keysize 2048 -validity 3650 -noprompt
    echo "::warning::Using a one-time Android key. Set the four ANDROID signing secrets for in-place updates."
    echo "This APK uses a one-time key. Keep your own signing key for future updates." >> "$GITHUB_STEP_SUMMARY"
fi
file="$out/CNE-1.1.0-Android-arm64.apk"
"$tools/zipalign" -f -P 16 4 "$apk" "$keydir/aligned.apk"
"$tools/apksigner" sign --ks "$keydir/store" --ks-key-alias "$ANDROID_KEY_ALIAS" --ks-pass env:ANDROID_STORE_PASSWORD --key-pass env:ANDROID_KEY_PASSWORD --out "$file" "$keydir/aligned.apk"
"$tools/apksigner" verify --verbose "$file"
"$tools/zipalign" -c -P 16 4 "$file"
"$tools/aapt2" dump badging "$file" > "$keydir/badging"
grep "^package:" "$keydir/badging"
grep -Fq "name='org.codenameengine.mobile'" "$keydir/badging"
grep -Fq "versionName='1.1.0'" "$keydir/badging"
grep -Eq "^(minSdkVersion|sdkVersion):'28'" "$keydir/badging"
grep -Fq "targetSdkVersion:'37'" "$keydir/badging"
grep -Fq "uses-permission: name='android.permission.VIBRATE'" "$keydir/badging"
python3 building/mobile/check_build.py "$file"
sha256sum "$file" >> "$GITHUB_STEP_SUMMARY"
