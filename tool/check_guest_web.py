"""Smoke test a guest release build on two isolated Chromium profiles."""

import os
import re
import threading
from contextlib import contextmanager
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright


@contextmanager
def local_site():
    directory = Path(__file__).resolve().parents[1] / "build" / "web"
    if not (directory / "main.dart.js").is_file():
        raise SystemExit("Build the Flutter web release first. See TESTING.md.")
    handler = partial(SimpleHTTPRequestHandler, directory=str(directory))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            yield f"http://127.0.0.1:{server.server_port}/#/connect"
        finally:
            server.shutdown()
            thread.join()


def choose(page, name):
    page.get_by_role("button", name=name, exact=True).click()


def answer(page, label, text):
    page.get_by_role("textbox", name=label, exact=True).click()
    # Flutter hands focus from the accessibility node to a native editor
    # asynchronously, particularly when returning from the other phone.
    editor = page.locator("textarea:focus, input:focus")
    expect(editor).to_be_editable()
    # Allow the focus and keyboard-inset transition to finish. A check of
    # the native DOM value alone can pass before Flutter commits the edit.
    page.wait_for_timeout(250)
    editor.fill(text)
    page.wait_for_timeout(250)
    expect(editor).to_have_value(text)
    editor.press("Tab")
    page.wait_for_timeout(250)
    assert text in page.locator("body").aria_snapshot(), (
        f"Uncommitted input for {label}"
    )


def copy_code(page, prefix):
    page.evaluate("navigator.clipboard.writeText('')")
    choose(page, "Copy code")
    # A Flutter share sheet can also send the code. Copy works on desktop.
    page.wait_for_function(
        "async prefix => (await navigator.clipboard.readText()).startsWith(prefix)",
        arg=prefix,
    )
    return page.evaluate("navigator.clipboard.readText()")


def open_round(page):
    page.wait_for_selector("flutter-view", state="attached")
    page.locator("flt-semantics-placeholder").first.evaluate("e => e.click()")
    choose(page, "Play by chat")


def phone(browser, url, errors):
    context = browser.new_context(
        viewport={"width": 390, "height": 844},
        permissions=["clipboard-read", "clipboard-write"],
    )
    page = context.new_page()
    page.on("pageerror", lambda err: errors.append(str(err)))
    page.goto(url)
    open_round(page)
    return page


def exercise(browser, url):
    errors = []
    picnic = "The surprise picnic"
    snow = "The first snow"
    a = phone(browser, url, errors)
    answer(a, "Your answer", picnic)
    choose(a, "Create invitation")
    invitation = copy_code(a, "HS1A.")
    assert picnic not in a.locator("body").aria_snapshot()

    b = phone(browser, url, errors)
    choose(b, "Join a round")
    answer(b, "Invitation code", invitation)
    choose(b, "See the question")
    answer(b, "Your answer", snow)
    choose(b, "Seal my reply")
    reply = copy_code(b, "HS1B.")
    assert picnic not in b.locator("body").aria_snapshot()

    a.bring_to_front()
    a.wait_for_function("navigator.serviceWorker.controller?.state === 'activated'")
    a.context.set_offline(True)
    a.reload()
    open_round(a)
    assert copy_code(a, "HS1A.") == invitation
    answer(a, "Reply code", reply)
    choose(a, "Reveal both answers")
    final_code = copy_code(a, "HS1C.")
    assert snow in a.locator("body").aria_snapshot()

    b.bring_to_front()
    # The previous copy confirmation may still cover the action below the
    # multiline field when an offline reload takes less than three seconds.
    expect(b.get_by_text(re.compile(r"Copied\. Send this code"))).to_be_hidden(
        timeout=10000
    )
    answer(b, "Final code", final_code)
    choose(b, "Reveal both answers")
    expect(b.get_by_role("button", name="Copy code")).to_have_count(0, timeout=15000)
    text = b.locator("body").aria_snapshot()
    assert picnic in text and snow in text
    choose(b, "Clear this round")
    choose(b, "Clear round")
    expect(b.get_by_role("button", name="Create invitation")).to_be_visible()
    assert snow not in b.locator("body").aria_snapshot()
    assert snow in a.locator("body").aria_snapshot()
    assert not errors, errors
    print(
        "PASS two guest phones, offline resume, sealed replies and independent clearing"
    )


if __name__ == "__main__":
    with local_site() as url, sync_playwright() as playwright:
        browser = playwright.chromium.launch(
            executable_path=os.getenv("CHROME_EXECUTABLE"),
            args=["--enable-unsafe-swiftshader"],
        )
        try:
            exercise(browser, url)
        finally:
            browser.close()
