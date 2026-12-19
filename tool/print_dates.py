"""Build the free, eight-sheet Pocket dates sampler with Python and ReportLab.

Run from any directory with 'python tool/print_dates.py'. The card titles
and numbers come from the app's ordered PD1 deck. The directions are short
versions for use when neither person has a screen.
"""

import ast
import re
from pathlib import Path

from reportlab import rl_config
from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A4
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen.canvas import Canvas

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "print" / "Pocket-dates.pdf"
INK = "#34233F"
MUTED = "#655671"
ROSE = "#B32C59"

# Dark ink, light header, instructions for each of the six activities.
GUIDES = {
    "cheer": (
        "#903D0C",
        "#FFF0D9",
        "Tell the story. A small win counts.",
        "Your partner invents a joyful headline and asks what made it special.",
        "Trade places for a second story.",
        "Make up a two-second celebration and try it together.",
    ),
    "thanks": (
        "#9A244F",
        "#FFE6F0",
        "Describe a kindness from your partner. Leave one detail out.",
        "Let them guess. Tell them one quality you noticed in them.",
        "Trade places for a second thank-you.",
        "Name this little superpower together.",
    ),
    "echo": (
        "#5D418E",
        "#F1E9FF",
        "Choose listening, encouragement or ideas. Share a light story.",
        "Your partner reflects one detail and asks “Did I get that right?”",
        "Make any corrections. Then swap roles.",
        "Name one thing that felt comfortable, or take a quiet moment.",
    ),
    "postcard": (
        "#175F83",
        "#E5F4FF",
        "Imagine this place. Pick a secret object and imitate its sound.",
        "Your partner guesses and adds one detail to the scene.",
        "Swap roles. Try a three-word clue.",
        "Make a postcard caption. Contribute three words each.",
    ),
    "invention": (
        "#784811",
        "#FFF4C9",
        "Name an imaginary customer. Pitch the invention in one sentence.",
        "Your partner adds a feature starting with “Yes, and it also…”",
        "They invent a flaw. You turn it into a selling point.",
        "Act out an ad with sound effects.",
    ),
    "hunt": (
        "#116356",
        "#DFF5EC",
        "Choose a real or imaginary object. Offer three clues.",
        "Your partner guesses, then gives it a very serious museum title.",
        "Swap roles to create a second exhibit.",
        "Connect your exhibits and give the museum a name.",
    ),
}


def deck():
    source = (ROOT / "lib" / "pocket_deck.dart").read_text(encoding="utf-8")
    groups = re.findall(
        r"^  (\w+)\(\s*'([^']+)',\s*(\d+),\s*'[^']+',\s*'[^']+',\s*(\[.*?\])",
        source,
        flags=re.S | re.M,
    )
    if [g[0] for g in groups] != list(GUIDES):
        raise ValueError("Check the PD1 deck order before printing")
    for key, title, minutes, raw in groups:
        cards = ast.literal_eval(raw)
        if len(cards) != 8 or not all(isinstance(p, str) for p in cards):
            raise ValueError("Expected eight prompts per activity")
        yield key, title, minutes, cards


def label(c, x, y, value, size, weight=600, color=INK, align="left"):
    c.setFillColor(HexColor(color))
    c.setFont(f"Nunito{weight}", size)
    {"left": c.drawString, "right": c.drawRightString, "center": c.drawCentredString}[
        align
    ](x, y, value)


def wrap(value, width, size, weight):
    lines = []
    line = ""
    for word in value.split():
        test = (line + " " + word).strip()
        if pdfmetrics.stringWidth(test, f"Nunito{weight}", size) > width:
            if not line:
                raise ValueError(value)
            lines.append(line)
            line = word
        else:
            line = test
    if len(lines) == 1 and weight == 900:
        # Balance two-line prompts so a single word never gets stranded.
        words = value.split()
        choices = [
            (" ".join(words[:i]), " ".join(words[i:])) for i in range(1, len(words))
        ]
        return min(
            choices,
            key=lambda pair: max(
                pdfmetrics.stringWidth(text, f"Nunito{weight}", size) for text in pair
            ),
        )
    return [*lines, line]


def symbol(c, key, x, y, color):
    c.saveState()
    c.translate(x, y)
    c.setLineWidth(1.45)
    c.setLineCap(1)
    c.setLineJoin(1)
    c.setStrokeColor(HexColor(color))
    c.setFillColor(HexColor(color))
    if key == "cheer":
        c.circle(0, 0, 4.3, stroke=1, fill=0)
        for _ in range(8):
            c.line(0, 6.8, 0, 9.2)
            c.rotate(45)
    elif key == "thanks":
        p = c.beginPath()
        p.moveTo(0, -7)
        p.curveTo(-16, 4, -5, 11, 0, 5)
        p.curveTo(5, 11, 16, 4, 0, -7)
        c.drawPath(p, fill=1, stroke=0)
    elif key == "echo":
        c.roundRect(-9, -4, 18, 12, 4, stroke=1, fill=0)
        c.line(-5, -4, -5, -8)
        c.line(-5, -8, 0, -4)
        for x in (-4, 0, 4):
            c.circle(x, 2, 0.9, fill=1, stroke=0)
    elif key == "postcard":
        for x, h in zip((-8, -4, 0, 4, 8), (2, 5, 9, 4, 2)):
            c.line(x, -h, x, h)
    elif key == "invention":
        c.circle(0, 2.8, 6)
        c.line(-3, -5.6, 3, -5.6)
        c.line(-1.5, -8.2, 1.5, -8.2)
        c.line(0, -3, 0, 1)
        c.line(-2, 2, 0, 1)
        c.line(2, 2, 0, 1)
    elif key == "hunt":
        c.line(-9, 3.5, 0, 8)
        c.line(0, 8, 9, 3.5)
        c.line(-9, 3.5, 9, 3.5)
        for x in (-6, 0, 6):
            c.line(x, 1, x, -5)
        c.line(-9, -7.5, 9, -7.5)
    c.restoreState()


def card(c, x, y, w, h, key, title, minutes, prompt, number):
    ink, tint, *steps = GUIDES[key]
    c.saveState()
    c.translate(x, y)
    c.setFillColor(HexColor(tint))
    c.roundRect(0, h - 35, w, 35, 10, fill=1, stroke=0)
    c.rect(0, h - 35, w, 18, fill=1, stroke=0)
    c.setStrokeColor(HexColor("#CCBFCE"))
    c.setLineWidth(0.6)
    c.roundRect(0, 0, w, h, 10, fill=0, stroke=1)
    symbol(c, key, 19, h - 17, ink)
    label(c, 36, h - 22, title, 13.4, 900, ink)
    label(c, w - 13, h - 21, minutes + " min", 10.3, 800, ink, "right")
    pos = h - 57
    for line in wrap(prompt, w - 28, 15.3, 900):
        label(c, 14, pos, line, 15.3, 900)
        pos -= 16
    pos -= 6
    for n, step in enumerate(steps, 1):
        label(c, 14, pos, str(n), 10.5, 900, ink)
        for line in wrap(step, w - 43, 10.8, 600):
            label(c, 29, pos, line, 10.8)
            pos -= 12.9
        pos -= 4.0
    if pos + 16.9 < 34:
        raise ValueError(f"Instructions touch the footer on {number}")
    c.setStrokeColor(HexColor("#E8E1E8"))
    c.line(14, 26, w - 14, 26)
    label(c, 14, 10, "HugShuffle", 9.7, 900, MUTED)
    label(c, w - 14, 10, f"PD1-{number:02}", 10.3, 900, ink, "right")
    c.restoreState()


def build():
    for weight in (600, 800, 900):
        family = f"Nunito{weight}"
        # The shipped static instances share a PostScript name. Give each
        # embedded subset its own identity to keep headings bold in the PDF.
        font = TTFont(family, str(ROOT / "assets" / (family + ".ttf")))
        font.face.name = family.encode("ascii")
        pdfmetrics.registerFont(font)
    TARGET.parent.mkdir(exist_ok=True)
    rl_config.useA85 = False
    c = Canvas(str(TARGET), pagesize=A4, invariant=1, pageCompression=1)
    c.setTitle("HugShuffle | Pocket dates for two")
    c.setAuthor("HugShuffle")
    width, height = A4
    margin, gutter, bottom, top = 28, 9, 53, height - 94
    w = (width - margin * 2 - gutter) / 2
    h = (top - bottom - 2 * gutter) / 3
    groups = list(deck())
    for sheet in range(8):
        label(c, margin, height - 33, "HugShuffle", 12, 900, ROSE)
        label(
            c, margin + 76, height - 33, f"/   SET {sheet+1:02} OF 08", 9.5, 800, MUTED
        )
        label(c, margin, height - 60, "Pocket dates for two", 24, 900)
        label(
            c,
            margin,
            height - 79,
            "Cut out the cards and pick one you both like. Either of you can skip or stop anytime.",
            10.6,
        )
        c.drawImage(
            str(ROOT / "assets/pair.png"),
            width - margin - 99,
            height - 85,
            width=106,
            height=71,
            mask="auto",
            preserveAspectRatio=True,
        )
        for index, (key, title, minutes, prompts) in enumerate(groups):
            x = margin + (index % 2) * (w + gutter)
            y = top - h - (index // 2) * (h + gutter)
            card(
                c,
                x,
                y,
                w,
                h,
                key,
                title,
                minutes,
                prompts[sheet],
                8 * index + sheet + 1,
            )
        label(c, margin, 32, "Playing apart?", 10.5, 900, ROSE)
        label(
            c,
            margin + 77,
            32,
            "Read a card aloud or share its code. In HugShuffle, open Play > Pocket dates > Enter card code.",
            9.8,
        )
        c.showPage()
    c.save()


if __name__ == "__main__":
    build()
