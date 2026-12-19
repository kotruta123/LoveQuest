"""Exercise a real 0.2, 0.3, 0.4 or 0.5 → 0.6 diary upgrade at a single local origin."""

import argparse
import json
import os
import re
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread

from playwright.sync_api import expect, sync_playwright


def worker_version(directory, app_version):
    version = json.loads((directory / "version.json").read_text())
    if version["app_name"] != "hugshuffle" or version["version"] != app_version:
        raise ValueError(f"Expected HugShuffle {app_version} in {directory}")
    index = (directory / "index.html").read_text()
    match = re.search(r'serviceWorkerVersion:\s*"(\d+)"', index)
    if not match or not (directory / "flutter_service_worker.js").is_file():
        raise ValueError(f"Missing Flutter worker in {directory}")
    return match[1]


def upgrade(page, origin, switch, previous_worker, current_worker):
    errors = []
    page.on("pageerror", lambda err: errors.append(str(err)))

    def worker(version):
        page.wait_for_function(
            """version => {
              const active = navigator.serviceWorker.controller
              return active?.state === 'activated' &&
                new URL(active.scriptURL).searchParams.get('v') === version
            }""",
            arg=version,
            timeout=60000,
        )

    def enable_semantics():
        page.wait_for_selector("flutter-view", state="attached", timeout=60000)
        page.locator("flt-semantics-placeholder").first.evaluate("e => e.click()")

    def tap(name):
        page.get_by_role("button", name=name, exact=True).click()
        page.wait_for_timeout(450)

    def answer(value):
        page.get_by_role("textbox").click()
        editor = page.locator("textarea:focus, input:focus")
        expect(editor).to_be_editable()
        editor.fill(value)
        expect(editor).to_have_value(value)

    page.goto(origin)
    worker(previous_worker)
    enable_semantics()
    tap("Answer")
    answer("Pancakes")
    tap("Hide & pass")
    assert "Pancakes" not in page.locator("body").aria_snapshot()
    tap("I’m Player 2")
    answer("A picnic")
    tap("Reveal both answers")
    tap("Save as a memory")
    expect(page.get_by_role("button", name="In your scrapbook")).to_be_visible()
    switch()
    page.reload()
    worker(current_worker)
    page.reload()
    enable_semantics()
    tap("See answers")
    expect(page.get_by_role("button", name="In your scrapbook")).to_be_visible()
    result = page.locator("body").aria_snapshot()
    assert "Pancakes" in result and "A picnic" in result
    tap("Done")
    page.get_by_role("tab", name="Us", exact=True).click()
    expect(
        page.get_by_role("button", name=re.compile("Love notes")).first
    ).to_be_attached()
    assert "25 XP" in page.locator("body").aria_snapshot()
    page.get_by_role("tab", name="Play", exact=True).click()
    expect(
        page.get_by_role("button", name=re.compile("Pocket dates")).first
    ).to_be_attached()
    assert not errors, errors
    print("PASS worker update, both answers, saved memory and 25 XP")


def check(previous):
    current = Path(__file__).resolve().parents[1] / "build" / "web"
    previous_version = json.loads((previous / "version.json").read_text())["version"]
    if previous_version not in ("0.2.0", "0.3.0", "0.4.0", "0.5.0"):
        raise ValueError("Supply a trusted 0.2.0, 0.3.0, 0.4.0 or 0.5.0 web release")
    old_worker = worker_version(previous, previous_version)
    new_worker = worker_version(current, "0.6.0")
    assert old_worker != new_worker
    root = previous

    class Files(SimpleHTTPRequestHandler):
        def __init__(self, *args, **kwargs):
            super().__init__(*args, directory=str(root), **kwargs)

    def switch():
        nonlocal root
        root = current

    with ThreadingHTTPServer(("127.0.0.1", 0), Files) as server, sync_playwright() as p:
        thread = Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            with p.chromium.launch(
                executable_path=os.getenv("CHROME_EXECUTABLE"),
                args=["--enable-unsafe-swiftshader"],
            ) as browser:
                page = browser.new_page(viewport={"width": 390, "height": 854})
                upgrade(
                    page,
                    f"http://127.0.0.1:{server.server_port}/",
                    switch,
                    old_worker,
                    new_worker,
                )
        finally:
            server.shutdown()
            thread.join()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "previous", type=Path, help="Trusted 0.2.0, 0.3.0, 0.4.0 or 0.5.0 web build directory"
    )
    check(parser.parse_args().previous.resolve())
