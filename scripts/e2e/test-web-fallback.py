"""Verify pure-node Web fallback: ASAR unpacking, long paths, web-cli.mjs without junctions, and EDR silent-exit auto-fallback."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


def stage_web_package(source: Path, dest: Path, dsh_cmd_body: str) -> None:
    """Create a staged copy of DSH-Portable with a controlled dsh.cmd stub and real app.asar."""
    dest.mkdir(parents=True, exist_ok=True)
    for item in ("plugins", "skills", "runtime", "template"):
        (dest / item).symlink_to((source / item).resolve(), target_is_directory=True)
    shutil.copytree(source / "scripts", dest / "scripts")
    for item in ("setup.ps1", "VERSION.json"):
        shutil.copy(source / item, dest / item)

    app_res = dest / "app/resources"
    (app_res / "runtime/cli/bin").mkdir(parents=True)
    (dest / "app/DeepSeek Harness.exe").touch()
    cli_stub = app_res / "runtime/cli/bin/dsh.cmd"
    cli_stub.write_text(dsh_cmd_body, encoding="utf-8")
    cli_stub.chmod(0o755)

    # Link the official app.asar, app.asar.unpacked, and primary-runtime into our isolated app/resources
    src_res = (source / "app/resources").resolve()
    (app_res / "app.asar").symlink_to(src_res / "app.asar")
    (app_res / "app.asar.unpacked").symlink_to(src_res / "app.asar.unpacked", target_is_directory=True)
    (app_res / "runtime/primary-runtime").symlink_to(src_res / "runtime/primary-runtime", target_is_directory=True)


def test_unpack_and_web_cli(source: Path, work: Path, node: str) -> None:
    work.mkdir(parents=True, exist_ok=True)
    manifest = json.loads((source / "VERSION.json").read_bytes())
    unpack_script = source / "scripts/unpack-asar.py"
    asar = source / "app/resources/app.asar"
    unpacked_src = source / "app/resources/app.asar.unpacked"
    dest = work / "app-unpacked"

    # 1. Negative test: mismatched expected SHA-256 MUST fail and MUST NOT write stamp.
    bad = subprocess.run(
        [sys.executable, str(unpack_script), str(asar), str(unpacked_src), str(dest),
         "--expected-sha256", "0" * 64],
        capture_output=True, text=True,
    )
    assert bad.returncode != 0, "Expected mismatch SHA-256 to fail"
    assert not (dest / ".asar-sha256").exists(), "Failed unpack must not write .asar-sha256"

    # 2. Negative test: corrupted ASAR archive MUST fail and clean staging.
    corrupt = work / "corrupt.asar"
    corrupt.write_bytes(b"not-a-valid-asar")
    bad2 = subprocess.run(
        [sys.executable, str(unpack_script), str(corrupt), str(unpacked_src), str(dest)],
        capture_output=True, text=True,
    )
    assert bad2.returncode != 0, "Expected corrupt ASAR to fail"
    assert not (dest / ".asar-sha256").exists()
    assert not (work / "app-unpacked.staging").exists()
    print("PASS unpack-asar negative tests", flush=True)

    # 3. Positive test: unpack real official app.asar and verify longest path + stamp + idempotency.
    res1 = subprocess.run(
        [sys.executable, str(unpack_script), str(asar), str(unpacked_src), str(dest),
         "--expected-sha256", manifest["asarSha256"]],
        capture_output=True, text=True,
    )
    assert res1.returncode == 0, f"Unpack failed:\n{res1.stdout}\n{res1.stderr}"
    assert (dest / ".asar-sha256").read_text().strip() == manifest["asarSha256"]
    long_file = (
        dest
        / "dsh/node_modules/@deepseek-ai/dsh-experimental-inspector/lib/devtools/models/"
          "issues_manager/descriptions/"
          "selectElementAccessibilityInteractiveContentAttributesSelectDescendant.md"
    )
    assert long_file.is_file(), "Missing >170 char devtools file after unpack"
    res2 = subprocess.run(
        [sys.executable, str(unpack_script), str(asar), str(unpacked_src), str(dest),
         "--expected-sha256", manifest["asarSha256"]],
        capture_output=True, text=True,
    )
    assert res2.returncode == 0 and "already up to date" in res2.stdout
    print("PASS unpack-asar real ASAR + idempotency", flush=True)

    # 4. Positive test: run scripts/web-cli.mjs --version WITHOUT any app-unpacked/runtime junction.
    fake_pkg = work / "cli-check"
    (fake_pkg / "scripts").mkdir(parents=True)
    shutil.copy(source / "scripts/web-cli.mjs", fake_pkg / "scripts/web-cli.mjs")
    (fake_pkg / "app/resources").mkdir(parents=True)
    (fake_pkg / "app/resources/app-unpacked").symlink_to(dest, target_is_directory=True)
    (fake_pkg / "app/resources/runtime").symlink_to((source / "app/resources/runtime").resolve(), target_is_directory=True)
    assert not (dest / "runtime").exists(), "Test must verify no app-unpacked/runtime junction is needed"
    ver = subprocess.run(
        [node, "--expose-internals", str(fake_pkg / "scripts/web-cli.mjs"), "--version"],
        capture_output=True, text=True,
    )
    assert ver.returncode == 0, f"web-cli.mjs --version failed:\n{ver.stdout}\n{ver.stderr}"
    assert manifest["dshVersion"] in ver.stdout, f"Unexpected version output: {ver.stdout!r}"
    print(f"PASS web-cli.mjs --version -> {ver.stdout.strip()} (no junction)", flush=True)


def test_silent_exit_fallback(source: Path, work: Path, pwsh: str, node: str) -> None:
    """Simulate SkyGuard/Bitdefender EDR silent exit (exit 0 + empty stdout) on dsh.cmd."""
    pkg = work / "pkg-fallback"
    # Stub dsh.cmd mimics DeepSeek Harness.exe silently exiting with code 0 and zero output.
    stage_web_package(source, pkg, "#!/bin/sh\nexit 0\n")

    user_home = work / "user-home"
    desktop_marker = user_home / ".dsh/sessions/keep-me"
    desktop_marker.parent.mkdir(parents=True)
    desktop_marker.write_text("desktop-untouched", encoding="utf-8")

    env = dict(
        os.environ,
        HOME=str(user_home),
        USERPROFILE=str(user_home),
        DSH_SETUP_PYTHON=sys.executable,
        DSH_SETUP_NODE=node,
    )
    env.pop("DSH_HOME", None)
    env.pop("DSH_PROFILE", None)

    run = subprocess.run(
        [pwsh, "-NoProfile", "-File", str(pkg / "setup.ps1"), "-NoPause", "-NoShortcut"],
        env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    )
    print(run.stdout, flush=True)
    assert run.returncode == 0, "Auto-fallback setup.ps1 failed"
    assert "Automatically switching to pure-node Web fallback mode" in run.stdout

    # Desktop home must NOT be modified or polluted
    assert desktop_marker.read_text(encoding="utf-8") == "desktop-untouched"
    assert not (user_home / ".dsh/profiles/desktop").exists()

    # Web home must contain all 8 plugins, runtime link, ASR, skills, playwrightme.json, and fallback marker
    web_home = pkg / "web-home"
    assert (web_home / ".web-fallback-active").is_file()
    assert (pkg / "app/resources/app-unpacked/.asar-sha256").is_file()
    assert (web_home / "dsh-runtimes/dsh-primary-runtime/dependencies/python").exists()
    assert (web_home / "meeting-workspace-v2/web/local-asr/current").is_file()
    assert (web_home / "playwrightme.json").is_file()
    assert (web_home / "skills/team-browser-workflow/SKILL.md").is_file()

    manifest = json.loads((source / "VERSION.json").read_bytes())
    profile = web_home / "profiles/web"
    cfg = json.loads((profile / "package.json").read_bytes())
    assert len(cfg["dependencies"]) == len(manifest["plugins"]) == 8
    for name, version in manifest["plugins"].items():
        pkg_json = profile / "node_modules" / name / "package.json"
        assert json.loads(pkg_json.read_bytes())["version"] == version
    print("PASS EDR silent-exit auto-fallback (8 plugins installed in isolated web-home)", flush=True)

    # Re-run explicit -Web to confirm idempotency and no stale repair noise
    run2 = subprocess.run(
        [pwsh, "-NoProfile", "-File", str(pkg / "setup.ps1"), "-Web", "-NoPause", "-NoShortcut"],
        env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    )
    assert run2.returncode == 0, f"Explicit -Web rerun failed:\n{run2.stdout}"
    assert "app-unpacked is already up to date" in run2.stdout
    assert "repairing a stale plugin" not in run2.stdout
    print("PASS explicit -Web idempotent rerun", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--current", type=Path, default=Path("payload/DSH-Portable"))
    parser.add_argument("--pwsh", default="pwsh")
    parser.add_argument("--node", default="node")
    if not __debug__:
        parser.error("Run with assertions enabled")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory).resolve()
        test_unpack_and_web_cli(args.current.resolve(), root / "unit", args.node)
        test_silent_exit_fallback(args.current.resolve(), root / "e2e", args.pwsh, args.node)
