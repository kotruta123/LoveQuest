"""Check private reflection, offline maps and optional services on a web build.

The default path does not require or contact a map service or account provider.
Pass --street to request real map tiles for a fixed test city after consent.
Pass --accounts on builds compiled with the public Supabase configuration.
"""

import argparse
import os
import re
from pathlib import Path
from urllib.parse import urlsplit

from playwright.sync_api import expect, sync_playwright
from check_guest_web import local_site


def run(browser, url, args):
    requests = []
    errors = []
    streets = []
    page = browser.new_page(
        locale="en-US", viewport={"width": 390, "height": 844}, service_workers="block"
    )
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on("request", lambda request: requests.append(request))
    page.on("response", lambda r: streets.append(r.status)
            if "openfreemap" in urlsplit(r.url).netloc else None)
    page.route("**/api/account", lambda r: r.fulfill(status=200, json={"signedIn": False}))
    page.goto(url.split("#")[0])
    page.wait_for_selector("flutter-view", state="attached", timeout=60000)
    page.locator("flt-semantics-placeholder").first.evaluate("e=>e.click()")

    def shot(key):
        if args.screenshots:
            page.wait_for_timeout(540)
            page.screenshot(path=args.screenshots / (key + ".png"))

    def press(name):
        page.get_by_role("button", name=re.compile(name)).first.click(timeout=20000)
        page.wait_for_timeout(600)

    def see(phrase):
        for _ in range(30):
            if phrase in page.locator("body").aria_snapshot():
                return
            page.wait_for_timeout(500)
        raise AssertionError(phrase)

    def enter(value):
        # Flutter may group the prompt and its choices into one textbox node.
        target = page.get_by_role("textbox").first
        box = target.bounding_box()
        target.click(position={"x": 40, "y": box["height"] - 22}, timeout=7000)
        field = page.locator("textarea:focus, input:focus")
        expect(field).to_be_editable()
        field.fill(value)
        page.wait_for_timeout(450)
        field.press("Tab")
        page.wait_for_timeout(350)

    see("Our map")
    shot("mobile")
    if args.accounts:
        press("^Account$")
        shot("account")
        press("^Create account$")
        see("Email address")
        shot("register")
        press("Back to sign in")
        press("Forgot your password")
        see("Send recovery code")
        shot("reset")
        press("^Back$")
        press("^Back$")
    press("Shame map")
    see("What happened?")
    shot("reflection")
    enter("SyntheticReflection391")
    see("SyntheticReflection391")
    press("^Back$")
    press("Shame map")
    see("What happened?")
    assert "SyntheticReflection391" not in page.locator("body").aria_snapshot()
    assert not any("SyntheticReflection391" in r.url + (r.post_data or "")
                   for r in requests)
    press("^Back$")
    press("Our map")
    see("Natural Earth")
    shot("world")
    enter("Bucharest")
    shot("search")
    press("Bucharest")
    press("Save on this device")
    see("Remove pin")
    shot("city")
    press("^Back$")
    press("Our map")
    see("Bucharest")
    see("Remove pin")
    press("Street map")
    see("Load map")
    assert not any("openfreemap" in urlsplit(r.url).netloc for r in requests)
    if args.street:
        press("Load map")
        see("OpenStreetMap")
        for _ in range(24):
            if 200 in streets:
                break
            page.wait_for_timeout(500)
        assert 200 in streets, streets
        shot("street")
    assert not errors, errors
    print("PASS private reflection clears, offline place survives and street map requires consent")
    page.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--screenshots", type=Path)
    parser.add_argument("--street", action="store_true")
    parser.add_argument("--accounts", action="store_true")
    args = parser.parse_args()
    if args.screenshots:
        args.screenshots.mkdir(parents=True, exist_ok=True)
    with local_site() as url, sync_playwright() as pw, pw.chromium.launch(
        executable_path=os.getenv("CHROME_EXECUTABLE"),
        args=["--enable-unsafe-swiftshader"],
    ) as chrome:
        run(chrome, url, args)
