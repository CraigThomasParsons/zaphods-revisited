"""Exercise the exported ZIP at a subpath like GitHub Pages, with no external services."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
from zipfile import ZipFile
import os

from playwright.sync_api import sync_playwright


def check(url):
    errors = []
    with sync_playwright() as pw:
        browser = pw.chromium.launch(
            executable_path=os.environ.get("CHROME_BIN"),
            args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader", "--disable-gpu-watchdog"],
        )
        page = browser.new_page(viewport={"width": 720, "height": 420}, has_touch=True, is_mobile=True)
        page.set_default_timeout(240_000)
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.on("console", lambda msg: print(msg.text[:250]) if msg.type == "error" else None)
        files = []
        page.on("request", lambda request: files.append(request.url))
        page.goto(url)
        page.tap("#tour")
        for _ in range(5):
            page.tap("#next")
            page.wait_for_function("document.getElementById('photo').naturalWidth > 0")
        assert not any(path.endswith((".wasm", ".pck")) for path in files)
        page.tap("#photos .close")
        page.tap("#play")
        page.wait_for_selector("#stick")
        page.select_option("#room", "dance_floor")
        page.tap("#home")
        page.tap("#play")
        assert page.is_visible("#room")
        assert not errors, errors
        browser.close()


if __name__ == "__main__":
    with TemporaryDirectory() as tmp:
        with ZipFile("dist/Zaphods-Web.zip") as archive:
            archive.extractall(Path(tmp) / "zaphods-revisited")
        handler = partial(SimpleHTTPRequestHandler, directory=tmp)
        with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
            Thread(target=server.serve_forever, daemon=True).start()
            try:
                check(f"http://127.0.0.1:{server.server_port}/zaphods-revisited/")
            finally:
                server.shutdown()
