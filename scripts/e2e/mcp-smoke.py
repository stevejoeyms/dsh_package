"""Assert the packaged runtime speaks the MCP contract: tools superset plus a status answer.

Accept a package directory, a directory containing package/, or a release .tgz.
Prints MCP-SMOKE OK / MCP-SMOKE FAIL so a gate can key on a stable substring.
"""
import argparse
import asyncio
import json
import os
import sqlite3
import subprocess
import sys
import tarfile
import tempfile
from contextlib import closing
from pathlib import Path

REQUIRED = "status,recall,remember,sync_now,memory_graph,memory_options,setup_memory"


def vendor_paths(pkg: Path) -> None:
    """Expose the package's own vendored pywin32 to this isolated process.

    The worker runs with -I -S, so neither site-packages nor .pth files are read.
    On Windows the vendored mcp client imports pywintypes, which lives inside the
    package at vendor/win32/lib and needs vendor/pywin32_system32 on the DLL path.
    Adding them here keeps the gate hermetic: it proves the package carries its own
    dependencies instead of borrowing them from the interpreter that runs the gate.
    """
    if sys.platform != "win32":
        return
    vendor = pkg / "vendor"
    if not (vendor / "win32").is_dir():
        raise SystemExit("MCP-SMOKE FAIL: vendored pywin32 missing under " + str(vendor)
                         + " (the bundled MCP client imports pywintypes on Windows)")
    for sub in ("win32", "win32/lib", "pywin32_system32"):
        path = vendor / sub
        if path.is_dir():
            sys.path.insert(0, str(path))
    dll_dir = vendor / "pywin32_system32"
    add_dll = getattr(os, "add_dll_directory", None)
    if add_dll and dll_dir.is_dir():
        add_dll(str(dll_dir))


def package_dir(path: Path) -> Path:
    if path.is_dir():
        if (path / "plugin_runtime.py").is_file():
            return path
        if (path / "package" / "plugin_runtime.py").is_file():
            return path / "package"
        raise SystemExit("MCP-SMOKE FAIL: no plugin_runtime.py under " + str(path))
    raise SystemExit("MCP-SMOKE FAIL: missing package directory")


def append_frame(path, event):
    from zstandard import ZstdCompressor
    with path.open("ab") as out:
        out.write(ZstdCompressor().compress((json.dumps(event) + "\n").encode()))


def message(identifier, text):
    return {"type": "user/message", "time": 1795555555555,
            "data": {"id": identifier, "source": {"kind": "user"},
                     "content": [{"type": "text", "text": text}]}}


async def sync_checks(client, scratch):
    import msvcrt

    async def call(name, **kwargs):
        response = await client.call_tool(name, kwargs)
        if response.isError:
            raise RuntimeError(f"{name} failed")
        return response.structuredContent or json.loads(response.content[0].text)

    db = scratch / "aimem/memory.db"
    path = scratch / "dsh/sessions/demo/session-e2e/session.v4.jsonl.zstd"
    path.parent.mkdir(parents=True, exist_ok=True)
    append_frame(path, {"type": "session", "cwd": "C:/demo/project", "version": 4})
    append_frame(path, message("u1", "以后默认用中文回答。releaseevidence593"))
    append_frame(path, message("u2", "我喜欢每周去游泳馆练习自由泳。"))

    before = (await call("status"))["maintenance"]
    with db.with_name(db.name + ".sync.lock").open("a+b") as handle:
        handle.seek(0)
        msvcrt.locking(handle.fileno(), msvcrt.LK_NBLCK, 1)
        try:
            busy = await call("sync_now")
            assert busy["status"] == "busy" and busy["outcome"] == "not_started", busy
            assert (await call("status"))["maintenance"] == before
        finally:
            handle.seek(0)
            msvcrt.locking(handle.fileno(), msvcrt.LK_UNLCK, 1)

    first = await call("sync_now", include_outlook=True)
    assert first["status"] == "ok" and first["sources"]["dsh"]["parsed"] == 1, first
    assert first["outlook"].get("reason") == "outlook_access_not_granted", first
    assert first["outlook"]["status"] == "disabled" and first["vector_index_ready"], first
    assert first["embedding"].get("dim") == 512, first
    cited = await call("recall", query="releaseevidence593")
    assert any(row.get("evidence_id") and "releaseevidence593" in row.get("excerpt", "")
               for row in cited["evidence"]), "missing citation"
    append_frame(path, message("u3", "新的测试记录 appendmarker926"))
    changed = await call("sync_now")
    assert changed["status"] == "ok" and changed["sources"]["dsh"]["parsed"] == 1, changed
    replay = await call("sync_now")
    assert replay["outcome"] == "no_change" and replay["sources"]["dsh"]["parsed"] == 0, replay
    with closing(sqlite3.connect(db.as_uri() + "?mode=ro", uri=True)) as conn:
        assert conn.execute("PRAGMA quick_check").fetchone()[0] == "ok"
        assert conn.execute("SELECT 1 FROM memory_embedding WHERE dim=512").fetchone()
        for marker in ("releaseevidence593", "appendmarker926"):
            count = conn.execute("SELECT count(*) FROM evidence WHERE source_type='dsh' "
                                 "AND instr(excerpt,?) > 0", (marker,)).fetchone()[0]
            assert count == 1, (marker, count)
    print("MCP-SYNC OK v4 busy outlook-disabled BGE512 citations append replay SQLite")


async def main(pkg: Path, required: list[str], scratch: Path, sync: bool) -> int:
    sys.path.insert(0, str(pkg / "vendor"))
    vendor_paths(pkg)
    from mcp import ClientSession, StdioServerParameters
    from mcp.client.stdio import stdio_client

    if sync:
        if not __debug__:
            raise RuntimeError("assertions required")
        home = scratch / "aimem"
        home.mkdir()
        (home / "config.json").write_text(json.dumps({
            "sources": {"dsh": str(scratch / "dsh/sessions")},
            "email": {"sync_enabled": False}, "backup": {"daily": False}, "llm": {"enabled": False}
        }), encoding="utf-8")
    params = StdioServerParameters(
        command=sys.executable,
        args=["-I", "-S", "-B", str(pkg / "plugin_runtime.py")],
        env={
            "AIMEM_HOME": str(scratch / "aimem"),
            "DSH_HOME": str(scratch / "dsh"),
            "AIMEM_PASSIVE_SYNC_INTERVAL_HOURS": "0",
            "AIMEM_IDLE_SYNC_SECONDS": "0",
        },
    )
    async with stdio_client(params) as (read, write), ClientSession(read, write) as client:
        await client.initialize()
        names = sorted(t.name for t in (await client.list_tools()).tools)
        missing = [name for name in required if name not in names]
        if missing:
            print("MCP-SMOKE FAIL: missing tools " + ",".join(missing) + " (have " + str(len(names)) + ")")
            return 1
        result = await client.call_tool("status", {})
        if result.isError:
            print("MCP-SMOKE FAIL: status returned an error")
            return 1
        payload = result.structuredContent or json.loads(result.content[0].text)
        if not isinstance(payload, dict) or not payload:
            print("MCP-SMOKE FAIL: status returned no object")
            return 1
        plugin = payload.get("plugin", {})
        if plugin.get("outlook_access") is not False or plugin.get("bundled_bge") is not True:
            print("MCP-SMOKE FAIL: unexpected mail grant or missing BGE")
            return 1
        if sync:
            await sync_checks(client, scratch)
        print("MCP-SMOKE OK tools=" + str(len(names)) + " required=" + str(len(required))
              + " status_keys=" + str(len(payload)))
    return 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package", type=Path)
    parser.add_argument("--expect", default=REQUIRED)
    parser.add_argument("--sync", action="store_true")
    args = parser.parse_args()
    timeout = 420 if args.sync else 60
    target = args.package.resolve()
    if target.suffix == ".tgz":
        # Loaded vendor DLLs remain locked on Windows until the client exits.
        with tempfile.TemporaryDirectory(prefix="mcp-smoke-pkg-") as tmp:
            with tarfile.open(target, "r:gz") as tar:
                tar.extractall(tmp, filter="data")
            worker = subprocess.run([sys.executable, "-I", "-S", "-B", __file__,
                                     str(Path(tmp) / "package"), "--expect", args.expect,
                                     *(["--sync"] if args.sync else [])], timeout=timeout + 60)
        raise SystemExit(worker.returncode)
    with tempfile.TemporaryDirectory(prefix="mcp-smoke-") as tmp:
        required = [x for x in args.expect.split(",") if x]
        raise SystemExit(asyncio.run(asyncio.wait_for(
            main(package_dir(target), required, Path(tmp).resolve(), args.sync), timeout=timeout)))
