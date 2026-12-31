set -euo pipefail
umask 077
out="$GITHUB_WORKSPACE/result"
mkdir -p "$out"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
python3 - "$stage" <<'PY'
import os
import plistlib
import shutil
import subprocess
import sys
from pathlib import Path
from xml.etree import ElementTree

package = ElementTree.parse('project.xml').find('.//{*}app[@package]').get('package')
roots = [Path(os.environ['RUNNER_TEMP']) / 'cne-products', Path('export/release/ios'),
         Path.home() / 'Library/Developer/Xcode/DerivedData']
found = {}
for root in roots:
    if not root.exists():
        continue
    for app in root.rglob('*.app'):
        if any(x in str(app).lower() for x in ('simulator', 'intermediates.noindex', 'debug-')):
            continue
        plist = app / 'Info.plist'
        if not plist.is_file():
            continue
        try:
            data = plistlib.loads(plist.read_bytes())
        except (ValueError, plistlib.InvalidFileException):
            continue
        platform = str(data.get('DTPlatformName', '')).lower()
        platforms = data.get('CFBundleSupportedPlatforms', [])
        executable = data.get('CFBundleExecutable', '')
        print(f"Checking {app} ({data.get('CFBundleIdentifier')}, {platform}, {platforms})")
        if data.get('CFBundleIdentifier') != package or data.get('CFBundlePackageType') != 'APPL':
            continue
        if data.get('CFBundleShortVersionString') != '1.1.0':
            print('Skipping unexpected app version', data.get('CFBundleShortVersionString'))
            continue
        if (platform and platform != 'iphoneos') or (platforms and 'iPhoneOS' not in platforms):
            continue
        if not platform and not platforms and 'iphoneos' not in str(app).lower():
            continue
        if not executable or Path(executable).name != executable or not (app / executable).is_file():
            continue
        archs = subprocess.check_output(['xcrun', 'lipo', '-archs', str(app / executable)], text=True).split()
        if 'arm64' in archs:
            found[app.resolve()] = executable
    if found:
        break
if len(found) != 1:
    sys.exit(f'::error::Expected one Release iPhoneOS arm64 app for {package}. Found {list(found)}.')
app, binary = next(iter(found.items()))
dest = Path(sys.argv[1]) / 'Payload' / app.name
shutil.copytree(app, dest, symlinks=True)
if not os.access(dest / binary, os.X_OK):
    sys.exit('::error::Missing executable bit on iOS binary')
print('Packaging', app)
PY
file="$out/CNE-1.1.0-iOS-unsigned.ipa"
(cd "$stage" && /usr/bin/zip -qyr "$stage/build.ipa" Payload)
unzip -tq "$stage/build.ipa"
unzip -Z1 "$stage/build.ipa" > "$stage/contents"
grep -Eq '^Payload/[^/]+\.app/Info\.plist$' "$stage/contents"
mv "$stage/build.ipa" "$file"
echo "Unsigned iOS arm64 build. Sign the IPA before installation." >> "$GITHUB_STEP_SUMMARY"
shasum -a 256 "$file" >> "$GITHUB_STEP_SUMMARY"
