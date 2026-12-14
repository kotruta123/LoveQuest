"""Test the offline review form with disposable release-check fixtures."""

import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from playwright.sync_api import expect, sync_playwright


ROOT = Path(__file__).resolve().parent
POLICIES = """SUPPORT_EMAIL=help@testingdomain.org
BILLING_TERMS_URL=https://testingdomain.org/terms
BILLING_PRIVACY_URL=https://testingdomain.org/privacy
"""
SERVICES = """SUPABASE_URL=https://stage.supabase.co
SUPABASE_ANON_KEY=sb_publishable_synthetic
GOOGLE_OAUTH=true
APPLE_OAUTH=true
ENABLE_STORE=true
REVENUECAT_IOS_KEY=appl_fixture
FIREBASE_PUSH=true
FIREBASE_API_KEY=client
FIREBASE_PROJECT_ID=staging
FIREBASE_APP_ID=1:123:ios:abc
FIREBASE_SENDER_ID=123
IOS_WIDGET=true
CUPID_PROVIDER_LABEL=Fixture
REFERRAL_URL=https://testingdomain.org/join
"""


def exercise(browser, folder):
    page = browser.new_page(viewport={"width": 320, "height": 780})
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.context.set_offline(True)
    # Some managed Chromium installations disable file:// navigation.
    # Keep the form fully offline even in that case.
    source = (ROOT / "release_review.html").read_text()
    page.set_content(source)
    config = folder / "public-settings"
    template = folder / "test-reviews.json"
    saved = folder / "saved.json"
    tool = ["node", ROOT / "release_check.mjs", "--defines", config]

    def load(target, features):
        config.write_text(POLICIES + features)
        data = subprocess.check_output([*tool, "--target", target, "--template"])
        template.write_bytes(data)
        page.locator("#file").set_input_files(template)
        expect(page.locator("#heading")).to_contain_text(json.loads(data)["version"])
        return json.loads(data)

    def download():
        with page.expect_download() as event:
            page.locator("#save").click()
        event.value.save_as(saved)
        return json.loads(saved.read_text())

    for target, count in [("web", 6), ("android", 9), ("ios", 9), ("all", 22)]:
        page.locator("#scope").select_option(target)
        expect(page.locator("article")).to_have_count(count)

    original = load("web", "")
    field = page.locator("#deviceAndUpgrade")
    for invalid in ("pending", "x", "https://testingdomain.org/private", "user@testingdomain.org"):
        field.fill(invalid)
        expect(page.locator("#save")).to_be_disabled()
    field.fill("Fixture-123")
    draft = download()
    original["reviews"]["deviceAndUpgrade"] = "Fixture-123"
    assert draft == original
    strict = [*tool, "--target", "web", "--release", "--evidence", saved]
    assert subprocess.run(strict, capture_output=True).returncode == 1

    page.goto("about:blank")
    page.set_content(source)
    page.locator("#file").set_input_files(saved)
    expect(field).to_have_value("Fixture-123")
    template.write_text('{"reviews":{"extra":"unknown"}}')
    page.locator("#file").set_input_files(template)
    expect(page.locator("#problem")).to_contain_text("Unable to open")
    expect(field).to_have_value("Fixture-123")
    for key in list(original["reviews"])[1:]:
        page.locator("#" + key).fill("Fixture-" + key)
    final = download()
    assert final["configuration"] == original["configuration"]
    subprocess.run(strict, check=True, capture_output=True)

    full = load("ios", SERVICES)
    expect(page.locator("article input")).to_have_count(len(full["reviews"]))
    assert len(full["reviews"]) == 22 and download() == full
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    assert not errors, errors
    print("PASS offline planning, draft recovery, malformed input and CLI round trip")


if __name__ == "__main__":
    with TemporaryDirectory() as tmp, sync_playwright() as p:
        with p.chromium.launch(executable_path=os.getenv("CHROME_EXECUTABLE")) as chromium:
            exercise(chromium, Path(tmp))
