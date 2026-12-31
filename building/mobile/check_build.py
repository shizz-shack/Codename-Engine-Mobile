from pathlib import Path
from struct import unpack_from
import sys
from xml.etree import ElementTree
from zipfile import ZipFile


def check(ok, message):
    if not ok:
        sys.exit("::error::" + message)


def project():
    tree = ElementTree.parse("project.xml")
    app = tree.find(".//{*}app[@package]")
    android = tree.find(".//{*}android[@target-sdk-version]")
    check(app is not None and app.get("version") == "1.1.0", "Expected Codename Engine 1.1.0")
    check(app.get("package") == "org.codenameengine.mobile", "Unexpected mobile app ID")
    check(android is not None and android.get("target-sdk-version") == "37"
          and android.get("minimum-sdk-version") == "28", "Expected Android minSdk 28 and targetSdk 37")
    check(Path("assets/images/menus/mobile-modlauncher.png").read_bytes()[:8] == b"\x89PNG\r\n\x1a\n",
          "Missing or invalid mods button icon")
    print("CNE 1.1.0 • Android 28–37 • " + app.get("package"))


def native(name, data):
    check(len(data) >= 64 and data[:6] == b"\x7fELF\x02\x01"
          and unpack_from("<HH", data, 16) == (3, 183), f"Expected an ARM64 shared library in {name}")
    table = unpack_from("<Q", data, 32)[0]
    size, count = unpack_from("<HH", data, 54)
    check(size >= 56 and table + count * size <= len(data), f"Invalid ELF header in {name}")
    loads = 0
    for i in range(count):
        pos = table + i * size
        if unpack_from("<I", data, pos)[0] != 1:
            continue
        loads += 1
        offset, address = unpack_from("<QQ", data, pos + 8)
        align = unpack_from("<Q", data, pos + 48)[0]
        check(align >= 16384 and (offset - address) % 16384 == 0, f"Missing 16 KB page alignment in {name}")
    check(loads > 0, f"Missing loadable segments in {name}")
    print(f"ARM64 / 16 KB verified for {name}")


def apk(path):
    with ZipFile(path) as archive:
        prefix = "lib/arm64-v8a/"
        libraries = {item for item in archive.namelist() if item.startswith(prefix) and item.endswith(".so")}
        missing = {prefix + lib for lib in ("libApplicationMain.so", "liblime.so", "libvlc.so", "libc++_shared.so")} - libraries
        check(not missing, "Missing APK libraries " + ", ".join(sorted(missing)))
        check(any(item.endswith("/images/menus/mobile-modlauncher.png") for item in archive.namelist()),
              "APK missing mods button icon")
        for resource in ("pause-button.png", "pause-button.xml", "pause-circle.png"):
            check(any(item.endswith("/images/ui/" + resource) for item in archive.namelist()),
                  "APK missing pause asset " + resource)
        for lib in sorted(libraries):
            native(lib, archive.read(lib))


if __name__ == "__main__":
    project()
    if len(sys.argv) > 1:
        apk(sys.argv[1])
