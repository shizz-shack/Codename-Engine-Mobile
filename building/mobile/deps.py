from pathlib import Path
import subprocess
import json
import os
import sys
import time

root = Path(__file__).resolve().parent
repos = json.loads((root / 'git.json').read_text())
libs = {"hxp":"1.3.2", "format":"3.8.0", "hxWebSockets":"1.4.0", "markdown":"1.1.3", "nape-haxe4":"2.0.22"}
work = Path(os.environ.get("RUNNER_TEMP", str(Path.cwd() / ".haxelib"))) / "cne-libs"
work.mkdir(parents=True, exist_ok=True)

def run(*cmd, cwd=None, retry=False):
    for i in range(3 if retry else 1):
        try:
            subprocess.run(cmd, cwd=cwd, check=True)
            return
        except subprocess.CalledProcessError:
            if not retry or i >= 2:
                raise
            time.sleep(4 * (i + 1))

if not os.environ.get("GITHUB_ACTIONS") and not Path(".haxelib").is_dir():
    run("haxelib", "newrepo")
for name, version in libs.items():
    run("haxelib", "install", name, version, "--quiet", "--always", retry=True)
    run("haxelib", "set", name, version)
for name, (repo, commit) in repos.items():
    folder = work / name
    if not (folder / ".git").exists():
        run("git", "init", "-q", str(folder))
        run("git", "remote", "add", "origin", "https://github.com/" + repo + ".git", cwd=folder)
    run("git", "fetch", "--quiet", "--depth=1", "origin", commit, cwd=folder, retry=True)
    run("git", "checkout", "--quiet", "--detach", commit, cwd=folder)
    if (folder / ".gitmodules").exists():
        run("git", "submodule", "update", "--init", "--recursive", "--jobs", "4", "--depth", "1", cwd=folder, retry=True)
    run("haxelib", "dev", name, str(folder))
run("haxelib", "list")
run(sys.executable, str(root / "patch.py"))
run("haxe", "compile.hxml", cwd=work / "hxcpp/tools/hxcpp")
run("haxe", "tools.hxml", cwd=work / "lime/tools")
run("haxe", "run.hxml", cwd=work / "lime/tools")
