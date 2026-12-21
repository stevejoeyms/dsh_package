"""Exercise setup with a real macOS DSH CLI in a disposable profile, without running a Windows app."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


def stage(source, work):
    cli = work / "app/resources/runtime/cli/bin/dsh.cmd"
    cli.parent.mkdir(parents=True)
    (work / "app/DeepSeek Harness.exe").touch()
    cli.write_text('#!/bin/sh\nexec "/Applications/DeepSeek Harness.app/Contents/Resources/runtime/cli/bin/dsh" "$@"\n')
    cli.chmod(0o755)
    for item in ("skills", "plugins", "runtime", "template", "scripts"):
        if (source / item).exists():
            (work / item).symlink_to((source / item).resolve(), target_is_directory=True)
    for item in ("setup.ps1", "VERSION.json"):
        shutil.copy(source / item, work)


def exercise(args, base):
    home = base / "合成 用户"
    profile = home / ".dsh/profiles/desktop"
    marker = home / ".dsh/sessions/marker"
    marker.parent.mkdir(parents=True)
    marker.write_text("before")
    profile.mkdir(parents=True)
    shutil.copy(args.current / "template/profile/package.json", profile)
    patch = profile / "cordis.patch.yml"
    patch.write_text("# custom\n[]\n")
    browser = home / ".dsh/playwrightme.json"
    browser.write_text('{"custom":true}')
    env = dict(os.environ, HOME=str(home), USERPROFILE=str(home), AIMEM_HOME=str(home / ".aimem"))
    env.pop("DSH_HOME", None)
    dev = home / "developer"
    for step, source in enumerate((args.previous, args.current, args.current, args.current)):
        work = base / ("测试 升级" if step else "测试 旧版")
        if not work.exists():
            stage(source, work)
        if step == 3:
            dev.mkdir()
            (dev / "package.json").write_text('{"name":"@local/ds-privacy","version":"0.1.0"}')
            link = profile / "node_modules/@local/ds-privacy"
            assert link.is_symlink()
            link.unlink()
            link.symlink_to(dev, target_is_directory=True)
        run = subprocess.run([args.pwsh, "-NoProfile", "-File", work / "setup.ps1", "-NoPause", "-NoShortcut"],
                             env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        print(run.stdout, flush=True)
        run.check_returncode()
        cfg = json.loads((profile / "package.json").read_bytes())
        expected_plugins = json.loads((source / "VERSION.json").read_bytes())["plugins"]
        assert len(cfg["dependencies"]) == len(expected_plugins) and len(cfg["dsh"]["profile"]["bundles"]) == len(expected_plugins) + 2
        assert marker.read_text() == "before" and patch.read_text().startswith("# custom")
        assert json.loads(browser.read_bytes())["custom"]
        if step == 2:
            assert "repairing a stale plugin" not in run.stdout
        if step == 3:
            assert (dev / "package.json").exists() and "dropped both pnpm locks" in run.stdout
        for name, version in json.loads((source / "VERSION.json").read_bytes())["plugins"].items():
            folder = profile / "node_modules" / name
            assert json.loads((folder / "package.json").read_bytes())["version"] == version
            if step:
                for lang in ("zh", "en"):
                    meta = json.loads((folder / f"locale/{lang}.json").read_bytes())["meta"]
                    assert meta["description"].strip() and meta["title"].strip()
        print("PASS", step, flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("previous", type=Path)
    parser.add_argument("--current", type=Path, default=Path("payload/DSH-Portable"))
    parser.add_argument("--pwsh", default="pwsh")
    if not __debug__:
        parser.error("Run with assertions enabled")
    with tempfile.TemporaryDirectory() as directory:
        exercise(parser.parse_args(), Path(directory).resolve())
