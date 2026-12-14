"""Record a short demo loop and a screenshot of each live agent for the portfolio cards.

Run with any Python that has Playwright, e.g. QuoteRunner's venv:
    ../QuoteRunner/.venv/bin/python scripts/capture.py            # all three
    ../QuoteRunner/.venv/bin/python scripts/capture.py jhola      # one

For each app it opens the live site at 1280x800, saves site/img/<app>.jpg, then starts its
recorded run (no model call), records it to site/img/<app>.webm and saves the finished
state as site/img/<app>-end.jpg.
"""
import os
import shutil
import sys
import tempfile
from pathlib import Path

from playwright.sync_api import sync_playwright

# Per app: the page that holds the recorded run, the control that starts it (no model call),
# and how many slow scroll steps to take first (Plainsight shows its first-look charts above the run).
APPS = {
    "jhola": ("https://jhola.ramiyer.tech/", "Play", 0),
    "plainsight": ("https://plainsight.ramiyer.tech/", "Play", 6),
    "quoterunner": ("https://quoterunner.ramiyer.tech/replay", "Play", 0),
}
IMG = Path(__file__).resolve().parent.parent / "site" / "img"
SIZE = {"width": 1280, "height": 800}
SECONDS = 22
# Optional: a Chromium binary when the venv's Playwright and the installed browsers differ in version.
CHROME = os.environ.get("CAPTURE_CHROME")


def capture(pw, name: str, url: str, play: str, scrolls: int) -> None:
    browser = pw.chromium.launch(executable_path=CHROME) if CHROME else pw.chromium.launch()
    # Screenshot without recording.
    page = browser.new_page(viewport=SIZE, device_scale_factor=1)
    page.goto(url, wait_until="networkidle")
    page.screenshot(path=str(IMG / f"{name}.jpg"), type="jpeg", quality=82)
    page.close()

    with tempfile.TemporaryDirectory() as tmp:
        ctx = browser.new_context(viewport=SIZE, record_video_dir=tmp, record_video_size=SIZE)
        page = ctx.new_page()
        page.goto(url, wait_until="networkidle")
        page.wait_for_timeout(800)
        for _ in range(scrolls):
            page.mouse.move(640, 500)
            page.mouse.wheel(0, 320)
            page.wait_for_timeout(1100)
        button = page.get_by_role("button", name=play, exact=True)
        if button.count() == 0:
            button = page.get_by_role("link", name=play, exact=True)
        if button.count():
            button.first.click()
        else:
            print(f"{name}: no '{play}' control found; recording the page as it is")
        page.wait_for_timeout(SECONDS * 1000)
        # The finished run makes the better still: it is the poster and the reduced-motion fallback.
        page.screenshot(path=str(IMG / f"{name}-end.jpg"), type="jpeg", quality=82)
        video = page.video.path()
        ctx.close()
        shutil.copy(video, IMG / f"{name}.webm")
    browser.close()
    print(f"{name}: saved {name}.jpg and {name}.webm")


def main() -> None:
    names = sys.argv[1:] or list(APPS)
    with sync_playwright() as pw:
        for name in names:
            capture(pw, name, *APPS[name])


if __name__ == "__main__":
    main()
