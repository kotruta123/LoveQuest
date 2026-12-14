"""Verify the guest arcade on a release build. Optionally capture review screens."""

import argparse
import os
from pathlib import Path
import re

from playwright.sync_api import sync_playwright, expect
from check_guest_web import local_site


def exercise(browser, url, viewport, folder):
    width, height, scale = viewport
    errors = []
    page = browser.new_page(
        viewport={"width": width, "height": height},
        device_scale_factor=scale,
    )
    page.on("pageerror", lambda err: errors.append(str(err)))

    def enable_semantics():
        page.wait_for_selector("flutter-view", state="attached", timeout=60000)
        page.locator("flt-semantics-placeholder").first.evaluate("e => e.click()")

    def button(name):
        return page.get_by_role("button", name=re.compile(name)).first

    def tap(name):
        button(name).click()
        # Allow the Flutter route animation to finish before taking a screenshot.
        page.wait_for_timeout(450)

    def tab(name):
        page.get_by_role("tab", name=name, exact=True).click()
        page.wait_for_timeout(450)

    def shot(label):
        if folder is not None:
            page.mouse.move(1, 1)
            page.wait_for_timeout(750)
            page.screenshot(path=folder / f"{width}-{label}.png")

    try:
        page.goto(url.split("#")[0])
        enable_semantics()
        # Wider layouts include the word "now" on this button.
        expect(button("^Answer( now)?$")).to_be_visible(timeout=20000)
        shot("home")
        tab("Play")
        shot("play")
        tap("Couples arcade")
        shot("arcade")
        tap("Four in Bloom")
        for column in [1, 2, 2, 3, 4, 3, 3, 4, 4, 6]:
            tap(f"^Column {column},")
        shot("bloom")
        tap("^Column 4,")
        expect(button("Back to arcade")).to_be_visible()
        assert "Flower wins in 11 moves" in page.locator("body").aria_snapshot()
        shot("result")
        tap("Back to arcade")
        tap("^Back$")
        tap("Plan a game night")
        tap("Get closer")
        tap("Start game night")
        expect(button("Play next")).to_be_visible()
        shot("lineup")
        tap("^Back$")
        tab("Us")
        tap("Love notes")
        tap("Write a note")
        expect(button("Fold and pass")).to_be_attached()
        shot("card")
        # Verify that a started lineup survives a new app instance.
        page.goto(url.split("#")[0])
        page.reload()
        enable_semantics()
        tab("Play")
        expect(button("Resume game night")).to_be_attached(timeout=20000)
        assert not errors, errors
        print(f"PASS {width}px arcade, lineup, mailbox and resume")
    finally:
        page.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--screenshots", type=Path, help="New folder for review PNGs")
    args = parser.parse_args()
    dimensions = [(390, 844, 1)]
    if args.screenshots:
        args.screenshots.mkdir(parents=True, exist_ok=False)
        dimensions += [(440, 956, 3), (360, 800, 3)]
    with local_site() as origin, sync_playwright() as playwright:
        chromium = playwright.chromium.launch(
            executable_path=os.getenv("CHROME_EXECUTABLE"),
            args=["--enable-unsafe-swiftshader"],
        )
        try:
            for size in dimensions:
                exercise(chromium, origin, size, args.screenshots)
        finally:
            chromium.close()
