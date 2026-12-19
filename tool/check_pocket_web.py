"""Test private matching and independent, offline guest card play."""

import argparse
import os
import re
from pathlib import Path

from check_guest_web import local_site
from playwright.sync_api import expect, sync_playwright


def exercise(browser, origin, captures):
    errors = []
    network = []

    def phone():
        context = browser.new_context(
            viewport={"width": 390, "height": 844},
            permissions=["clipboard-read", "clipboard-write"],
        )
        page = context.new_page()
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.goto(origin.split("#")[0] + "#/play")
        page.wait_for_selector("flutter-view", state="attached", timeout=60000)
        page.locator("flt-semantics-placeholder").first.evaluate("node=>node.click()")
        tap(page, "Pocket dates")
        page.wait_for_function(
            "navigator.serviceWorker.controller?.state === 'activated'"
        )
        context.set_offline(True)
        page.on(
            "request", lambda r: network.append(r.method) if r.method != "GET" else None
        )
        return page

    def tap(page, label):
        page.get_by_role("button", name=re.compile(label)).first.click()
        page.wait_for_timeout(450)

    def snapshot(page):
        return page.locator("body").aria_snapshot()

    def shot(page, title):
        if captures:
            page.mouse.move(1, 1)
            page.wait_for_timeout(600)
            page.screenshot(path=captures / f"390-{title}.png")

    a = phone()
    shot(a, "dates")
    tap(a, "Match privately")
    tap(a, "Good news club")
    tap(a, "Little things")
    tap(a, "Hide & pass")
    assert "Good news club" not in snapshot(a) and "Little things" not in snapshot(a)
    shot(a, "pass")
    tap(a, "Choose my activities")
    tap(a, "Little things")
    tap(a, "Find our match")
    assert "Good news club" not in snapshot(a) and "Little things" in snapshot(a)
    shot(a, "cardplay")
    tap(a, "Copy card code")
    a.wait_for_function(
        "async () => (await navigator.clipboard.readText()).startsWith('PD1-')"
    )
    code = a.evaluate("navigator.clipboard.readText()")
    assert re.fullmatch(r"PD1-\d{2}", code) and 9 <= int(code[4:]) <= 16

    b = phone()
    tap(b, "Enter card code")
    shot(b, "join")
    box = b.get_by_role("textbox")
    expect(box).to_have_count(1)
    box.click()
    editor = b.locator("textarea:focus, input:focus")
    expect(editor).to_be_editable()
    editor.fill(code)
    expect(editor).to_have_value(code)
    tap(b, "Open card")
    assert code in snapshot(b) and "Little things" in snapshot(b)
    assert "Your partner starts" in snapshot(b)
    assert "Different card" not in snapshot(b)
    tap(b, "Next step")
    assert "2 / 4" in snapshot(b) and "1 / 4" in snapshot(a)
    shot(b, "respond")
    tap(b, "Stop for now")
    a.bring_to_front()
    for _ in range(3):
        tap(a, "Next step")
    tap(a, "Finish together")
    expect(a.get_by_role("button", name="Back to pocket dates")).to_be_visible()
    shot(a, "finish")
    assert not errors, errors
    assert not network, network
    print("PASS private handoff, 2 offline profiles, shared card and independent exit")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--screenshots", type=Path, help="New directory for review images"
    )
    args = parser.parse_args()
    if args.screenshots:
        args.screenshots.mkdir(parents=True, exist_ok=False)
    with local_site() as url, sync_playwright() as pw, pw.chromium.launch(
        executable_path=os.getenv("CHROME_EXECUTABLE"),
        args=["--enable-unsafe-swiftshader"],
    ) as chrome:
        exercise(chrome, url, args.screenshots)
