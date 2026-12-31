set -euo pipefail
target="$1"
if [[ "$target" = android ]]; then
    export ANDROID_SDK="$ANDROID_HOME"
    export ANDROID_SETUP=true
    export ANDROID_NDK_ROOT="$ANDROID_HOME/ndk/27.2.12479018"
    export ANDROID_NDK_HOME="$ANDROID_NDK_ROOT"
    export ANDROID_HOST=linux-x86_64
    export PATH="$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/linux-x86_64/bin:$PATH"
    for name in ANDROID_SDK ANDROID_NDK_ROOT JAVA_HOME; do
        haxelib run lime config "$name" "${!name}" -nocffi
    done
    haxelib run lime config ANDROID_SETUP true -nocffi
    for name in ANDROID_SETUP ANDROID_SDK ANDROID_NDK_ROOT ANDROID_NDK_HOME ANDROID_HOST; do
        echo "$name=${!name}" >> "$GITHUB_ENV"
    done
    echo "$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/linux-x86_64/bin" >> "$GITHUB_PATH"
    test -x "$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/linux-x86_64/bin/clang++"
fi
haxelib run lime rebuild hxcpp -nocffi
if [[ "$target" = android ]]; then
    project="$(haxelib libpath lime)/project"
    protocols="$project/lib/sdl/wayland-protocols"
    generated="$project/lib/sdl/wayland-generated-protocols"
    mkdir -p "$generated"
    for xml in "$protocols"/*.xml; do
        [[ -f "$xml" ]] || continue
        base="$generated/$(basename "$xml" .xml)-client-protocol"
        wayland-scanner client-header "$xml" "$base.h"
        wayland-scanner private-code "$xml" "$base.c"
    done
    haxelib run lime rebuild linux -64 -release -nocolor -nocffi
    haxelib run lime rebuild tools
    haxelib run lime rebuild android -release -nocolor -arm64
elif [[ "$target" = ios ]]; then
    haxelib run lime rebuild mac -release -nocolor -nocffi
    haxelib run lime rebuild tools
    haxelib run lime rebuild ios -release -nocolor
else
    exit 2
fi
