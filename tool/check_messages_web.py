"""Exercise the Flutter release in two languages with a local Worker fixture."""

import argparse
import json
import os
import re
import subprocess
from pathlib import Path

from check_guest_web import local_site
from playwright.sync_api import expect, sync_playwright


def run(browser, url, fixture, captures):
    ops=[]
    def backend(route):
        raw = route.request.post_data
        assert 'Fictional chat' not in raw and 'Привет' not in raw
        assert "48.857" not in raw and "2.352" not in raw
        ops.append(json.loads(raw)["op"])
        fixture.stdin.write(raw + "\n")
        fixture.stdin.flush()
        status, data = json.loads(fixture.stdout.readline())
        route.fulfill(status=status, content_type="application/json", body=data)

    errors = []

    def phone(lang, w, h):
        page = browser.new_page(
            locale=lang,
            viewport={"width": w, "height": h},
            permissions=["clipboard-read", "clipboard-write", "geolocation"],
            geolocation={"latitude":48.85661,"longitude":2.35224},
            service_workers="block",
        )
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.route("**/api/duo", backend)
        page.goto(url.split("#")[0])
        page.wait_for_selector("flutter-view", state="attached", timeout=60000)
        page.locator("flt-semantics-placeholder").first.evaluate("e=>e.click()")
        page.wait_for_timeout(1000)
        return page

    def shot(p, key):
        if captures:
            p.wait_for_timeout(540)
            p.screenshot(path=captures / (key + ".png"))

    def press(p, name, idx=0):
        print(name,flush=True)
        p.get_by_role("button", name=re.compile(name)).nth(idx).click(timeout=12000)
        p.wait_for_timeout(600)

    def see(p, phrase):
        for _ in range(30):
            if phrase in p.locator("body").aria_snapshot():
                return
            p.wait_for_timeout(500)
        raise AssertionError(phrase)

    a = phone("en-US", 1240, 900)
    shot(a,"home")
    press(a,"Chat & maps")
    shot(a,"lobby")
    press(a,"New room")
    press(a,"Create room")
    press(a,"Copy room code")
    code = a.evaluate("navigator.clipboard.readText()")
    assert re.fullmatch("[0-9a-f]{32}", code)
    b = phone("en-US", 390, 844)
    press(b,"Chat & maps")
    press(b,"Join a room")
    def input_text(page,text):
        page.get_by_role("textbox").first.click()
        editor=page.locator("textarea:focus, input:focus")
        expect(editor).to_be_editable()
        page.wait_for_timeout(300)
        editor.fill(text)
        page.wait_for_timeout(360)
        editor.press("Tab")
        page.wait_for_timeout(250)
    input_text(b, code)
    press(b,"Join a room")
    see(b,"No messages yet")
    input_text(b,"Fictional chat • Привет")
    press(b,"^Send$")
    see(b,"Fictional chat")
    a.bring_to_front()
    see(a,"Fictional chat")
    press(a,"Stickers")
    shot(a,"stickers")
    press(a,"Heart hug")
    b.bring_to_front()
    see(b,"Heart hug")
    shot(b,"chat")
    press(b,"Quick replies")
    press(b,"Tell me more")
    a.bring_to_front()
    see(a,"Tell me more")
    shot(a,"conversation")
    assert "signals" not in ops and "locate" not in ops
    def tab(page, name):
        page.get_by_role("tab",name=name,exact=True).click()
        page.wait_for_timeout(450)
    tab(a,"Room settings")
    shot(a,"privacy")
    a.get_by_role("switch",name="Show when I’m online").click(timeout=10000)
    see(b,"Partner is online")
    tab(a,"Map")
    tab(b,"Map")
    shot(a,"geo-choice")
    press(a,"Share for 15 minutes")
    press(a,"Share for 15 minutes",-1)
    see(a,"Sharing your location")
    see(b,"Your partner is sharing a location")
    shot(b,"position")
    press(a,"Stop sharing")
    see(b,"No location shared")
    assert "stop" in ops
    assert not errors, errors
    print("PASS private two-device chat, sticker, quick reply, opt-in status, simulated location and stop")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--screenshots", type=Path)
    args = parser.parse_args()
    if args.screenshots:
        args.screenshots.mkdir(parents=True, exist_ok=True)
    with local_site() as url, sync_playwright() as pw, subprocess.Popen(
        ["node", str(Path(__file__).with_name("room_fixture.mjs"))],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        text=True,
    ) as fixture, pw.chromium.launch(
        executable_path=os.getenv("CHROME_EXECUTABLE"),
        args=["--enable-unsafe-swiftshader"],
    ) as chrome:
        run(chrome, url, fixture, args.screenshots)
