"""Check isolated client's module resolution against an actual Windows tgz on any OS."""
import importlib.machinery
import runpy
import sys
import tarfile
import tempfile
from pathlib import Path
from unittest.mock import patch

configure = runpy.run_path(str(Path(__file__).with_name("mcp-smoke.py")))["configure_vendor"]
with tempfile.TemporaryDirectory() as scratch, tarfile.open(sys.argv[1], "r:gz") as archive:
    root = Path(scratch) / "package"
    archive.extractall(scratch, filter="data")
    vendor = root / "vendor"
    with patch("os.add_dll_directory", create=True) as register, patch.object(sys, "path", []):
        handle = configure(root)
        register.assert_called_once_with(str(vendor / "pywin32_system32"))
        assert handle is register.return_value
        spec = importlib.machinery.PathFinder.find_spec("pywintypes")
        assert Path(spec.origin) == vendor / "win32/lib/pywintypes.py"
        assert str(vendor / "win32") in sys.path
        (vendor / "pywin32_system32/pywintypes312.dll").unlink()
        try:
            configure(root)
        except RuntimeError as error:
            assert "missing packaged" in str(error)
        else:
            raise AssertionError("missing DLL accepted")
print("PASS vendor module paths and missing DLL rejection (no native loading)")
