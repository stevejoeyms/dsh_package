"""Assert the packaged runtime speaks the MCP contract: tools superset plus a status answer.

Accept a package directory, a directory containing package/, or a release .tgz.
Prints MCP-SMOKE OK / MCP-SMOKE FAIL so a gate can key on a stable substring.
"""
import argparse
import asyncio
import json
import os
import site
import sys
import tarfile
import tempfile
from pathlib import Path

REQUIRED = "status,recall,remember,sync_now,memory_graph"


def package_dir(path: Path) -> Path:
    if path.is_dir():
        if (path / "plugin_runtime.py").is_file():
            return path
        if (path / "package" / "plugin_runtime.py").is_file():
            return path / "package"
        raise SystemExit("MCP-SMOKE FAIL: no plugin_runtime.py under " + str(path))
    return Path()  # caller extracts


async def main(pkg: Path, required: list[str]) -> int:
    site.addsitedir(str(pkg / "vendor"))
    from mcp import ClientSession, StdioServerParameters
    from mcp.client.stdio import stdio_client

    scratch = Path(tempfile.mkdtemp(prefix="mcp-smoke-"))
    params = StdioServerParameters(
        command=sys.executable,
        args=["-I", "-S", "-B", str(pkg / "plugin_runtime.py")],
        env={
            **os.environ,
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
        print("MCP-SMOKE OK tools=" + str(len(names)) + " required=" + str(len(required))
              + " status_keys=" + str(len(payload)))
    return 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package", type=Path)
    parser.add_argument("--expect", default=REQUIRED)
    args = parser.parse_args()
    target = args.package.resolve()
    if target.suffix == ".tgz":
        with tempfile.TemporaryDirectory(prefix="mcp-smoke-pkg-") as tmp:
            with tarfile.open(target, "r:gz") as tar:
                tar.extractall(tmp, filter="data")
            pkg = Path(tmp) / "package"
            code = asyncio.run(main(pkg, [x for x in args.expect.split(",") if x]))
        raise SystemExit(code)
    raise SystemExit(asyncio.run(main(package_dir(target), [x for x in args.expect.split(",") if x])))