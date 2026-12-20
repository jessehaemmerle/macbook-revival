import os

import pytest

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")


@pytest.fixture(scope="session", autouse=True)
def qt_app():
    """One QGuiApplication for the whole run, shut down explicitly before Python exits.
    Letting interpreter teardown destroy it while QObjects are alive segfaults."""
    from PySide6.QtGui import QGuiApplication
    app = QGuiApplication.instance() or QGuiApplication([])
    yield app
    import gc
    gc.collect()
    app.clipboard().clear()   # see FileBrowser._release_clipboard
    app.processEvents()
    app.shutdown()
