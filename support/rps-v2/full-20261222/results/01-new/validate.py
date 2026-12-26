"""Validate all N packets with the shared blind review format."""
import sys
from pathlib import Path
import runpy

sys.dont_write_bytecode = True
import generate  # noqa: E402

shared = runpy.run_path(
    str(Path(__file__).resolve().parent.parent / "01R-evidence/validate.py")
)
if __name__ == "__main__":
    shared["main"](
        generate, "2f2e4fd35cc6b8473b5188ff9d28383bbd30ac7ff5a601484ba3920faa450ae5"
    )
