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
    def backend(route):
        fixture.stdin.write(route.request.post_data + "\n")
        fixture.stdin.flush()
        status, data = json.loads(fixture.stdout.readline())
        route.fulfill(status=status, content_type="application/json", body=data)

    errors = []

    def phone(lang, w, h):
        page = browser.new_page(
            locale=lang,
            viewport={"width": w, "height": h},
            permissions=["clipboard-read", "clipboard-write"],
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
        p.get_by_role("button", name=re.compile(name)).nth(idx).click(timeout=12000)
        p.wait_for_timeout(600)

    def see(p, phrase):
        for _ in range(30):
            if phrase in p.locator("body").aria_snapshot():
                return
            p.wait_for_timeout(500)
        raise AssertionError(phrase)

    a = phone("ru-RU", 1360, 910)
    shot(a, "desktop")
    press(a, "Игры для двоих")
    shot(a, "games")
    press(a, "^Онлайн$", 1)
    press(a, "Создать комнату")
    press(a, "Скопировать код комнаты")
    code = a.evaluate("navigator.clipboard.readText()")
    assert re.fullmatch("[0-9a-f]{32}", code)
    b = phone("ro-RO", 390, 844)
    shot(b, "romanian")
    press(b, "Jocuri în doi")
    press(b, "Intră într-o cameră")
    b.get_by_role("textbox").click()
    editor = b.locator("textarea:focus, input:focus")
    expect(editor).to_be_editable()
    b.wait_for_timeout(300)
    editor.fill(code)
    b.wait_for_timeout(300)
    editor.press("Tab")
    b.wait_for_timeout(350)
    press(b, "Intră într-o cameră")
    see(b, "E rândul perechii tale")
    a.bring_to_front()
    see(a, "Твой ход")
    shot(a, "host")
    press(a, "−1")
    b.bring_to_front()
    see(b, "E rândul tău")
    shot(b, "guest")
    press(b, "−2")
    press(b, "Bună mutare")
    a.bring_to_front()
    see(a, "Партнёр · Хороший ход!")
    see(a, "Твой ход")
    press(a, "Завершить для обоих")
    a.get_by_role("button", name="Завершить для обоих", exact=True).last.click()
    b.bring_to_front()
    see(b, "Camera a fost închisă.")
    assert not errors, errors
    print("PASS two isolated locales, private room, turns, reaction, revocation")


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
