"""Unpack Electron app.asar into app-unpacked and merge app.asar.unpacked (long-path safe)."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import struct
import subprocess
import sys


def win_long(path: Path) -> str:
    raw = os.path.abspath(str(path))
    if os.name != "nt":
        return raw
    if raw.startswith("\\\\?\\"):
        return raw
    if raw.startswith("\\\\"):
        return "\\\\?\\UNC\\" + raw[2:]
    return "\\\\?\\" + raw


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(win_long(path), "rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def remove_tree(path: Path) -> None:
    target = win_long(path)
    if not os.path.exists(target):
        return

    def on_error(func, failed_path, _exc_info):
        os.chmod(failed_path, stat.S_IWRITE)
        func(failed_path)

    shutil.rmtree(target, onerror=on_error)


def extract_asar(asar_path: Path, dest_dir: Path) -> int:
    dest_long = win_long(dest_dir)
    os.makedirs(dest_long, exist_ok=True)
    count = 0
    with open(win_long(asar_path), "rb") as stream:
        header_info = stream.read(16)
        if len(header_info) != 16:
            raise ValueError("Invalid ASAR archive: truncated header")
        size_pickle = struct.unpack("<I", header_info[4:8])[0]
        json_len = struct.unpack("<I", header_info[12:16])[0]
        if size_pickle < 8 or json_len == 0:
            raise ValueError("Invalid ASAR archive: bad header lengths")
        raw_header = stream.read(json_len)
        if len(raw_header) != json_len:
            raise ValueError("Invalid ASAR archive: truncated header JSON")
        header = json.loads(raw_header.decode("utf-8"))
        if not isinstance(header, dict) or not isinstance(header.get("files"), dict):
            raise ValueError("Invalid ASAR archive: missing root files map")
        base_offset = 8 + size_pickle
        file_size = os.fstat(stream.fileno()).st_size

        def walk(node: dict, current_dir: str) -> None:
            nonlocal count
            os.makedirs(current_dir, exist_ok=True)
            for name, info in node.get("files", {}).items():
                if name in ("", ".", "..") or "/" in name or "\\" in name:
                    raise ValueError(f"Unsafe ASAR entry name: {name!r}")
                target = os.path.join(current_dir, name)
                if "files" in info:
                    walk(info, target)
                elif info.get("unpacked"):
                    continue
                elif "link" in info:
                    continue
                else:
                    offset = base_offset + int(info["offset"])
                    size = int(info["size"])
                    if offset < base_offset or size < 0 or offset + size > file_size:
                        raise ValueError(f"ASAR entry out of bounds: {name}")
                    stream.seek(offset)
                    with open(target, "wb") as out:
                        remaining = size
                        while remaining > 0:
                            chunk = stream.read(min(remaining, 1024 * 1024))
                            if not chunk:
                                raise ValueError(f"Unexpected EOF reading ASAR entry: {name}")
                            out.write(chunk)
                            remaining -= len(chunk)
                    count += 1

        walk(header, dest_long)
    return count


def merge_unpacked(unpacked_dir: Path, dest_dir: Path) -> None:
    if not unpacked_dir.exists():
        return
    if os.name == "nt":
        proc = subprocess.run(
            [
                "robocopy",
                str(unpacked_dir),
                str(dest_dir),
                "/E",
                "/NFL",
                "/NDL",
                "/NJH",
                "/NJS",
                "/NC",
                "/NS",
                "/NP",
            ],
            capture_output=True,
            text=True,
        )
        if proc.returncode >= 8:
            raise RuntimeError(
                f"robocopy failed (exit={proc.returncode}): {proc.stdout}\n{proc.stderr}"
            )
    else:
        shutil.copytree(unpacked_dir, dest_dir, dirs_exist_ok=True)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("asar", type=Path, help="Path to app.asar")
    parser.add_argument("unpacked", type=Path, help="Path to app.asar.unpacked")
    parser.add_argument("dest", type=Path, help="Destination app-unpacked directory")
    parser.add_argument("--expected-sha256", default="", help="Optional expected ASAR SHA-256")
    args = parser.parse_args()

    if not args.asar.is_file():
        print(f"[web-setup] Missing ASAR archive: {args.asar}", file=sys.stderr)
        return 1

    actual_sha = sha256_file(args.asar).lower()
    if args.expected_sha256 and actual_sha != args.expected_sha256.strip().lower():
        print(
            f"[web-setup] ASAR SHA-256 mismatch: expected {args.expected_sha256}, got {actual_sha}",
            file=sys.stderr,
        )
        return 1

    stamp_file = args.dest / ".asar-sha256"
    cli_marker = (
        args.dest
        / "dsh"
        / "node_modules"
        / "@deepseek-ai"
        / "dsh-desktop-host"
        / "lib"
        / "cli.js"
    )
    if (
        stamp_file.is_file()
        and cli_marker.is_file()
        and stamp_file.read_text(encoding="utf-8").strip().lower() == actual_sha
    ):
        print(f"[web-setup] app-unpacked is already up to date ({actual_sha[:12]})")
        return 0

    staging = args.dest.parent / (args.dest.name + ".staging")
    remove_tree(staging)
    try:
        print(f"[web-setup] unpacking {args.asar.name} for pure-node Web mode...")
        count = extract_asar(args.asar, staging)
        merge_unpacked(args.unpacked, staging)
        staged_cli = (
            staging
            / "dsh"
            / "node_modules"
            / "@deepseek-ai"
            / "dsh-desktop-host"
            / "lib"
            / "cli.js"
        )
        if not os.path.isfile(win_long(staged_cli)):
            raise RuntimeError("Unpacked runtime is missing dsh-desktop-host/lib/cli.js")
        remove_tree(args.dest)
        os.rename(win_long(staging), win_long(args.dest))
        with open(win_long(stamp_file), "w", encoding="utf-8") as out:
            out.write(actual_sha + "\n")
        print(f"[web-setup] unpacked {count} files into {args.dest.name}")
        return 0
    except Exception as exc:
        remove_tree(staging)
        print(f"[web-setup] failed to unpack ASAR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
