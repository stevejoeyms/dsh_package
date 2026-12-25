"""Build a Windows x64 candidate from pinned inputs in .tmp (Python 3.12+)."""
import base64
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
INPUT = ROOT / ".tmp"
LOCK = json.loads((ROOT / "sources.json").read_bytes())
BASE = INPUT / "DSH-Portable-1.0.6-win-x64.zip"
DESKTOP = INPUT / "dsh.exe"


def digest(path, algorithm="sha256"):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, algorithm).digest()


def run(*args, cwd=ROOT):
    subprocess.run(args, cwd=cwd, check=True)


def checkout(work):
    for name, commit in LOCK["sources"].items():
        with tempfile.TemporaryFile() as stream:
            subprocess.run(["git", "archive", commit], cwd=INPUT / name, stdout=stream, check=True)
            stream.seek(0)
            with tarfile.open(fileobj=stream) as archive:
                archive.extractall(work / name, filter="data")


def stage_runtime(base, work, payload):
    for entry in base.infolist():
        path = entry.filename.removeprefix("DSH-Portable-1.0.6/")
        if entry.is_dir() or not path.startswith(("runtime/playwright/", "skills/meeting-")):
            continue
        target = payload / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(base.read(entry))
    expected = work / "ds_playwright/intranet-browser/sources.json"
    actual = payload / "runtime/playwright/sources.json"
    if json.loads(expected.read_bytes()) != json.loads(actual.read_bytes()):
        raise ValueError("Playwright runtime lock changed")
    descriptor = {"node": "node/node.exe", "cli": "vendor/node_modules/@playwright/mcp/cli.js"}
    (payload / "runtime/playwright/playwrightme.json").write_text(json.dumps(descriptor))
    for skill in (payload / "skills").glob("meeting-*"):
        shutil.copytree(work / "ds_plugin/package/contracts", skill / "contracts")
    browser = work / "ds_playwright/team-edition"
    skill = payload / "skills/team-browser-workflow"
    skill.mkdir()
    shutil.copy(browser / "SKILL.md", skill)
    if (browser / "references").exists():
        shutil.copytree(browser / "references", skill / "references")
    shutil.copytree(work / "ds_analysis/.dsh/skills", payload / "skills", dirs_exist_ok=True)
    shutil.copytree(work / "dsh-ppt/plugins/ppt-expert/skills/ppt-expert", payload / "skills/ppt-expert")
    run("node", "scripts/stage-asr.mjs", work / "ds_plugin/package", INPUT / "asr", payload / "template")


def aimem_assets(base, assets):
    # Reuse only the Windows dependencies. The model and plugin come from Git.
    directories = {"vendor": "site-packages", "embed/bin": "local-embed/bin", "licenses": "licenses"}
    name = "DSH-Portable-1.0.6/plugins/local-aimem-memory-0.1.26.tgz"
    with base.open(name) as stream, tarfile.open(fileobj=stream, mode="r|gz") as archive:
        for member in archive:
            if not member.isfile():
                continue
            for src, dest in directories.items():
                prefix = f"package/{src}/"
                if member.name.startswith(prefix):
                    target = assets / dest / member.name[len(prefix):]
                    target.parent.mkdir(exist_ok=True, parents=True)
                    if not target.exists():
                        target.write_bytes(archive.extractfile(member).read())
    versions = []
    for meta in sorted((assets / "site-packages").glob("*.dist-info/METADATA")):
        dist = meta.parent.name.removesuffix(".dist-info")
        name, version = dist.rsplit("-", 1)
        versions.append(f"{name}=={version}")
    (assets / "requirements-win-amd64-py312.lock").write_text("\n".join(versions) + "\n")


def stage_ppt(work):
    """The dsh-ppt plugin folder lacks the engine that the repo keeps at its root; copy it in."""
    repo = work / "dsh-ppt"
    plugin = repo / "plugins/ppt-expert"
    names = ["ppt_expert_engine", "presets", "templates", "themes", "third_party", "scripts",
             "pyproject.toml", "requirements.txt"]
    # The offline launchers ship as separate release assets, not inside the bundle.
    offline = shutil.ignore_patterns("install_win_offline.ps1", "use_offline.ps1", "use_ppt_expert.cmd")
    for name in names:
        if (repo / name).is_dir():
            shutil.copytree(repo / name, plugin / name, ignore=offline)
        else:
            shutil.copy(repo / name, plugin / name)
    manifest = plugin / "package.json"
    meta = json.loads(manifest.read_bytes())
    meta["files"] += names
    manifest.write_bytes((json.dumps(meta, ensure_ascii=False, indent=2) + "\n").encode("utf-8"))
    return "dsh-ppt/plugins/ppt-expert"


def plugins(work, payload):
    out = payload / "plugins"
    out.mkdir()
    npm_cmd = [os.environ["NODE_EXE"], os.environ["NPM_CLI"]] if os.environ.get("NPM_CLI") else ["npm"]
    for source in [
        "ds_plugin/package",
        "ds_privacy",
        "ds_playwright/playwrightme-connection/plugin",
        "dsh_email/package",
        "dsh-jira",
        stage_ppt(work),
    ]:
        run(*npm_cmd, "pack", "--offline", "--ignore-scripts", "--cache", work / "npm-cache", "--pack-destination", out,
            cwd=work / source)
    run(sys.executable, work / "ds_analysis/scripts/build_plugin_package.py", "--out-dir", out)
    run(sys.executable, work / "ds_aimem/dsh-plugin/build_release.py", "--out-dir", out)
    versions = {}
    artifacts = {}
    for path in sorted(out.glob("*.tgz")):
        with tarfile.open(path) as archive:
            meta = json.load(archive.extractfile("package/package.json"))
            archive.getmember("package/cordis.patch.yml")
            for key in [".", "./client"]:
                entry = meta.get("exports", {}).get(key)
                if entry:
                    archive.getmember("package/" + entry.removeprefix("./"))
            if meta.get("dsh", {}).get("client"):
                # The app requests <pkg>/client.js and serves it as a classic script;
                # a client entry under any other name ships a bundle that never loads.
                archive.getmember("package/client.js")
                if meta.get("exports", {}).get("./client") != "./client.js":
                    raise ValueError(f"{meta['name']}: exports['./client'] must be ./client.js")
            if meta["exports"].get("./locale/*.json") != "./locale/*.json":
                raise ValueError(f"{path.name}: missing locale export")
            for language in ("zh", "en"):
                copy = json.load(archive.extractfile(f"package/locale/{language}.json"))["meta"]
                if not all(isinstance(copy.get(k), str) and copy[k].strip() for k in ("title", "description")):
                    raise ValueError(f"{path.name}: incomplete {language} install copy")
                if language == "zh" and copy["description"] != meta["description"]:
                    raise ValueError(f"{path.name}: inconsistent install copy")
            versions[meta["name"]] = meta["version"]
            artifacts[path.name] = digest(path).hex()
    expected = {"dsh-meeting-workspace", "@local/data-expert", "@local/aimem-memory",
                "@local/playwrightme-connection", "@local/ds-privacy", "dsh-email-copilot",
                "dsh-jira-assistant", "@local/ppt-expert"}
    if set(versions) != expected or len(artifacts) != len(expected):
        raise ValueError("Missing or duplicate plugin")
    return versions, artifacts


def stage_extension(payload):
    spec = LOCK["playwrightExtension"]
    folder = "playwright-extension-" + spec["version"]
    source = INPUT / (folder + ".zip")
    if digest(source).hex() != spec["sha256"]:
        raise ValueError("Playwright extension checksum mismatch")
    target = payload / "extensions/playwright"
    with zipfile.ZipFile(source) as archive:
        archive.extractall(target.parent)
    (target.parent / folder).rename(target)
    manifest = json.loads((target / "manifest.json").read_bytes())
    if manifest["version"] != spec["version"] or manifest["manifest_version"] != 3:
        raise ValueError("Unexpected Playwright extension version")


def build(work):
    if digest(BASE).hex() != LOCK["baseSha256"]:
        raise ValueError("Base release checksum mismatch")
    if base64.b64encode(digest(DESKTOP, "sha512")).decode() != LOCK["desktopSha512"]:
        raise ValueError("Desktop checksum mismatch")
    checkout(work)
    payload = work / "DSH-Portable"
    shutil.copytree(ROOT / "portable", payload)
    for script in payload.glob("*.cmd"):
        script.write_text(script.read_text(), newline="\r\n")
    stage_extension(payload)
    app = payload / "app"
    seven_zip = os.environ.get("SEVEN_ZIP", "7z")
    run(seven_zip, "x", DESKTOP, f"-o{app}", "-y")
    nested = app / "$PLUGINSDIR/app-64.7z"
    if nested.is_file():
        # Current 7-Zip on Windows stops at the NSIS layer; the application is the archive inside.
        inner = nested.rename(work / "app-64.7z")
        shutil.rmtree(app)
        run(seven_zip, "x", inner, f"-o{app}", "-y")
    (app / "resources/app-update.yml").unlink(missing_ok=True)
    runtime = json.loads((app / "resources/runtime/primary-runtime/runtime.json").read_bytes())
    if (runtime["desktopVersion"], runtime["platform"], runtime["arch"]) != (LOCK["dshVersion"], "win32", "x64"):
        raise ValueError("Unexpected Desktop runtime")
    with zipfile.ZipFile(BASE) as base:
        stage_runtime(base, work, payload)
        aimem_assets(base, work / "ds_aimem/dsh-plugin/build-assets")
    versions, artifacts = plugins(work, payload)
    manifest = {key: LOCK[key] for key in ("packageVersion", "dshVersion", "sources", "playwrightExtension")}
    manifest["asarSha256"] = digest(app / "resources/app.asar").hex()
    manifest.update(platform="win32-x64", plugins=versions, artifacts=artifacts,
                    releaseAsset=f"DSH-Portable-{LOCK['packageVersion']}-win-x64.zip")
    (payload / "VERSION.json").write_text(json.dumps(manifest, indent=2) + "\n")
    for name in ["README.md", "THIRD-PARTY.md", "LICENSE", "scripts/verify-package.ps1"]:
        shutil.copy(ROOT / name, payload)
    (payload / "docs").mkdir()
    shutil.copy(ROOT / "docs/E2E.md", payload / "docs")
    return payload


if __name__ == "__main__":
    destination = ROOT / "payload/DSH-Portable"
    if destination.exists():
        sys.exit("Move the existing payload/DSH-Portable before rebuilding")
    with tempfile.TemporaryDirectory(dir=INPUT) as tmp:
        result = build(Path(tmp))
        destination.parent.mkdir(exist_ok=True)
        result.rename(destination)
