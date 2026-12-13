"""Run AIMem source suites in isolated mode. Windows gets zstandard from the pinned tgz."""
import argparse
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import unittest


def run(suite, vendor):
    if vendor:
        sys.path.insert(0, vendor)
    if suite == "core":
        tests = unittest.defaultTestLoader.discover("src/aimem/tests", top_level_dir="src")
    else:
        tests = unittest.defaultTestLoader.discover("dsh-plugin")
    result = unittest.TextTestRunner(stream=sys.stdout, verbosity=0).run(tests)
    return int(not result.wasSuccessful() or result.testsRun <= len(result.skipped))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("suite", choices=["core", "plugin"])
    parser.add_argument("--tgz", type=Path)
    parser.add_argument("--vendor")
    args = parser.parse_args()
    if args.tgz:
        with tempfile.TemporaryDirectory(prefix="aimem-tests-") as tmp:
            with tarfile.open(args.tgz, "r:gz") as archive:
                files = [m for m in archive if m.isfile() and m.name.startswith("package/vendor/zstandard/")]
                if not files:
                    parser.error("missing bundled zstandard")
                archive.extractall(tmp, members=files, filter="data")
            # Wait for the worker to unload native modules before removing them.
            worker = subprocess.run([sys.executable, "-I", "-B", "-X", "utf8", __file__,
                                     args.suite, "--vendor", str(Path(tmp) / "package/vendor")])
        raise SystemExit(worker.returncode)
    raise SystemExit(run(args.suite, args.vendor))
