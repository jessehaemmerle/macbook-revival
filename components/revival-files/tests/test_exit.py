"""Regression: closing Dateien after copying files must not crash (clipboard teardown)."""
import subprocess
import sys
from pathlib import Path

SCRIPT = r"""
import os, sys
os.environ["QT_QPA_PLATFORM"] = "offscreen"
sys.path.insert(0, sys.argv[1])
from pathlib import Path
from PySide6.QtCore import QTimer
from PySide6.QtGui import QGuiApplication
from revival_files.backend import FileBrowser
app = QGuiApplication([])
d = Path(sys.argv[2]); (d / "a.txt").write_text("x")
b = FileBrowser(d)
b.select(0, False, False)
b.copy()
QTimer.singleShot(50, app.quit)
sys.exit(app.exec())
"""


def test_quit_after_copy_exits_cleanly(tmp_path):
    root = Path(__file__).resolve().parent.parent
    r = subprocess.run([sys.executable, "-c", SCRIPT, str(root), str(tmp_path)], capture_output=True, timeout=30)
    assert r.returncode == 0, r.stderr.decode()[-500:]
