"""Assert the aimem plugin version fields agree, optionally against an expected build version."""
import argparse
import json
import re
import sys
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", type=Path)
    parser.add_argument("--expect", default="")
    args = parser.parse_args()
    init = args.repo / "src" / "aimem" / "__init__.py"
    manifest = args.repo / "dsh-plugin" / "package.json"
    match = re.search(r'__version__ = "([^"]+)"', init.read_text(encoding="utf-8"))
    if not match:
        print("VERSION FAIL: no __version__ in " + str(init))
        return 1
    source = match.group(1)
    packaged = json.loads(manifest.read_text(encoding="utf-8"))["version"]
    if source != packaged:
        print("VERSION FAIL: __version__=" + source + " package.json=" + packaged)
        return 1
    if args.expect and source != args.expect:
        print("VERSION FAIL: built=" + source + " expected=" + args.expect)
        return 1
    print("VERSION OK " + source)
    return 0


if __name__ == "__main__":
    sys.exit(main())
