"""Entry point: `revival-files [PATH]`."""
from __future__ import annotations

import os
import sys
from pathlib import Path

from PySide6.QtCore import QSize, QUrl
from PySide6.QtGui import QGuiApplication, QIcon, QPixmap
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickImageProvider

from .backend import FileBrowser
from .settings import SharedSettings

QML_DIR = Path(__file__).resolve().parent.parent / "qml"
if not QML_DIR.is_dir():
    QML_DIR = Path("/usr/share/revival/files/qml")


class ThemeIconProvider(QQuickImageProvider):
    """image://icon/<freedesktop icon name> – icons from the system theme (Papirus)."""

    def __init__(self):
        super().__init__(QQuickImageProvider.Pixmap)

    def requestPixmap(self, name, size, requested):
        s = requested if requested.isValid() and requested.width() > 0 else QSize(64, 64)
        icon = QIcon.fromTheme(name)
        if icon.isNull():
            icon = QIcon.fromTheme("text-x-generic")
        pm = icon.pixmap(s)
        if size is not None:
            size.setWidth(pm.width()); size.setHeight(pm.height())
        return pm if not pm.isNull() else QPixmap(s)


def start_path(argv: list[str]) -> Path:
    """Folder to open: a path or a file:// URI (from `revival-files %U`); a file opens its folder."""
    home = Path.home()
    if len(argv) < 2:
        return home
    arg = argv[1]
    url = QUrl(arg)
    if url.scheme():
        if not url.isLocalFile():
            return home
        arg = url.toLocalFile()
    p = Path(arg).expanduser()
    if p.is_file():
        p = p.parent
    return p if p.is_dir() else home


def main(argv: list[str] | None = None) -> int:
    argv = sys.argv if argv is None else argv
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
    QGuiApplication.setApplicationName("Dateien")
    QGuiApplication.setDesktopFileName("revival-files")
    app = QGuiApplication(argv)
    if not QIcon.themeName() or QIcon.themeName() == "hicolor":
        QIcon.setThemeName("Papirus")
    app.setWindowIcon(QIcon.fromTheme("system-file-manager"))

    browser = FileBrowser(start_path(argv))
    settings = SharedSettings()

    engine = QQmlApplicationEngine()
    for p in os.environ.get("QML_IMPORT_PATH", "").split(":"):
        if p:
            engine.addImportPath(p)
    engine.addImageProvider("icon", ThemeIconProvider())
    ctx = engine.rootContext()
    ctx.setContextProperty("browser", browser)
    ctx.setContextProperty("fileModel", browser.model)
    ctx.setContextProperty("sharedSettings", settings)
    engine.load(QUrl.fromLocalFile(str(QML_DIR / "Main.qml")))
    if not engine.rootObjects():
        return 1
    # test/automation hooks: REVIVAL_FILES_VIEW=list, REVIVAL_FILES_SELECT=<name>
    if os.environ.get("REVIVAL_FILES_VIEW"):
        browser.viewMode = os.environ["REVIVAL_FILES_VIEW"]
    sel = os.environ.get("REVIVAL_FILES_SELECT")
    if sel:
        row = browser.model.row_of(str(browser.path) + "/" + sel)
        if row >= 0:
            browser.select(row, False, False)
            engine.rootObjects()[0].setProperty("current", row)
    return app.exec()


if __name__ == "__main__":
    sys.exit(main())
