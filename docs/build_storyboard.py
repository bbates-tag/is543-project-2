#!/usr/bin/env python3
"""Draws the wireframe storyboard: docs/storyboard.svg and docs/storyboard.png.

Run from the project root:  python3 docs/build_storyboard.py
The PNG step needs Google Chrome.
"""
import pathlib, subprocess
from xml.sax.saxutils import escape

DOCS = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

PW, PH = 220, 440            # phone size
COL, Y1, Y2 = 316, 200, 800  # column pitch, top of row 1 phones, top of row 2 phones
W, H = 1880, 1280            # canvas


def X(col):                  # left edge of a column (1-based)
    return 40 + (col - 1) * COL


out = []


def add(s):
    out.append(s)


def text(x, y, s, size=12.5, anchor="start", weight="normal", fill="#222", extra=""):
    add(f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" '
        f'font-weight="{weight}" fill="{fill}" {extra}>{escape(s)}</text>')


# ---------- wireframe parts (coordinates are inside the phone) ----------

def nav(title, left=None, right=None):
    if left:
        text(14, 38, left, 12, fill="#555")
    if right:
        text(206, 38, right, 12, "end", "bold", "#555")
    text(14, 68, title, 18, weight="bold")


def field(y, label, h=30):
    add(f'<rect x="14" y="{y}" width="192" height="{h}" rx="6" fill="#f3f3f3" stroke="#999"/>')
    text(22, y + 20, label, 12, fill="#777")


def button(y, label):
    add(f'<rect x="14" y="{y}" width="192" height="32" rx="8" fill="#444"/>')
    text(110, y + 21, label, 13, "middle", "bold", "#fff")


def link(y, label):
    text(14, y, label, 12.5, extra='text-decoration="underline"')


def destructive(y, label):
    add(f'<rect x="14" y="{y}" width="192" height="30" rx="8" fill="none" stroke="#a33" stroke-dasharray="4 3"/>')
    text(110, y + 20, label, 12, "middle", fill="#a33")


def row(y, left, right=None, chevron=True):
    text(14, y + 19, left, 12.5)
    if right:
        text(190 if chevron else 206, y + 19, right, 11.5, "end", fill="#666")
    if chevron:
        text(206, y + 20, "›", 15, "end", fill="#999")
    add(f'<line x1="14" y1="{y + 30}" x2="206" y2="{y + 30}" stroke="#ccc"/>')


def section(y, label):
    text(14, y, label, 10, weight="bold", fill="#888", extra='letter-spacing="1"')


def tabbar(active):
    add('<line x1="0" y1="392" x2="220" y2="392" stroke="#999"/>')
    for x, name in ((62, "Nearby"), (158, "Profile")):
        on = name == active
        text(x, 418, name, 12, "middle", "bold" if on else "normal", "#111" if on else "#888")
        if on:
            add(f'<rect x="{x - 26}" y="424" width="52" height="3" fill="#111"/>')


def mapbox(y, h):
    add(f'<rect x="14" y="{y}" width="192" height="{h}" fill="#e9e9e9" stroke="#999"/>')
    add(f'<path d="M14 {y + h * .6} L206 {y + h * .3} M70 {y} L110 {y + h} M150 {y} L170 {y + h}" '
        f'stroke="#fff" stroke-width="5" fill="none"/>')
    for px, py in ((60, .35), (128, .62), (176, .25)):
        add(f'<circle cx="{px}" cy="{y + h * py}" r="6" fill="#444"/>')
    text(110, y + h - 8, "MAP", 10, "middle", "bold", "#888")


def photo(x, y, w, h, label=None):
    add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#eee" stroke="#999"/>')
    add(f'<path d="M{x} {y} L{x + w} {y + h} M{x + w} {y} L{x} {y + h}" stroke="#ccc"/>')
    if label:
        text(x + w / 2, y + h / 2 + 4, label, 10, "middle", "bold", "#666",
             'paint-order="stroke" stroke="#eee" stroke-width="6"')


# ---------- the ten screens ----------

def sign_in():
    nav("Sign In")
    field(90, "Email")
    field(130, "Password")
    button(180, "Sign In")
    link(245, "Create account ›")


def sign_up():
    nav("Sign Up", left="‹ Sign In")
    field(90, "Display name")
    field(130, "Email")
    field(170, "Password")
    button(220, "Sign Up")


def nearby():
    nav("Nearby")
    field(82, "Search restaurants")
    mapbox(122, 118)
    row(246, "Thai Garden", "3 dishes")
    row(278, "Luigi's Pizza", "1 dish")
    row(310, "Taco Stand", "no dishes yet")
    tabbar("Nearby")


def restaurant():
    nav("Thai Garden", left="‹ Nearby", right="+")
    text(14, 92, "100 N University Ave, Provo", 11.5, fill="#666")
    section(126, "DISHES (BEST FIRST)")
    row(134, "Pad Thai", "★ 4.5 (2)")
    row(166, "Green Curry", "★ 3.0 (1)")
    row(198, "Mango Sticky Rice", "no reviews")
    tabbar("Nearby")


def dish():
    nav("Pad Thai", left="‹ Thai Garden", right="Edit")
    photo(14, 80, 192, 78, "DISH PHOTO")
    link(176, "Add or Replace Photo")
    text(14, 204, "★ 4.5 (2)", 15, weight="bold")
    text(206, 204, "$13.50", 12.5, "end")
    text(14, 224, "Rice noodles, peanuts, lime", 11.5, fill="#666")
    section(254, "REVIEWS")
    link(274, "Add Review / Edit Your Review")
    row(284, "5 ★  Brady", chevron=False)
    text(14, 330, "Best in town.", 11.5, fill="#666")
    row(338, "4 ★  Alex", chevron=False)
    tabbar("Nearby")


def dish_form():
    nav("Add / Edit Dish", left="Cancel", right="Save")
    field(90, "Name")
    field(130, "Description (optional)")
    field(170, "Price (optional)")
    destructive(224, "Delete Dish (edit only)")


def review_form():
    nav("Add / Edit Review", left="Cancel", right="Save")
    section(98, "PAD THAI")
    text(110, 138, "★ ★ ★ ★ ☆", 26, "middle")
    text(110, 158, "tap a star: 1 to 5", 10.5, "middle", fill="#777")
    field(176, "Comment (optional)", h=70)
    destructive(266, "Delete Review (edit only)")


def photo_picker():
    nav("Dish Photo", right="Done")
    section(98, "CHOOSE FROM LIBRARY")
    for i in range(6):
        photo(14 + (i % 3) * 66, 108 + (i // 3) * 66, 60, 60)
    destructive(256, "Remove Photo (if mine)")


def profile():
    nav("Profile")
    row(82, "Brady", chevron=False)
    link(134, "Edit Profile")
    section(166, "MY REVIEWS")
    row(174, "5 ★  Pad Thai")
    row(206, "5 ★  Margherita")
    button(262, "Sign Out")
    destructive(304, "Delete Account")
    tabbar("Profile")


def edit_profile():
    nav("Edit Profile", left="Cancel", right="Save")
    field(90, "Display name")


def phone(col, top, number, title, draw, sheet=False):
    x = X(col)
    label = f"{number}  {title}" + ("  (sheet)" if sheet else "")
    add(f'<rect x="{x}" y="{top - 30}" width="{PW}" height="24" rx="6" fill="#333"/>')
    text(x + PW / 2, top - 13, label, 13, "middle", "bold", "#fff")
    add(f'<rect x="{x}" y="{top}" width="{PW}" height="{PH}" rx="28" fill="#fff" stroke="#333" stroke-width="2.5"/>')
    add(f'<rect x="{x + 85}" y="{top + 8}" width="50" height="6" rx="3" fill="#aaa"/>')
    add(f'<g transform="translate({x},{top})">')
    draw()
    add('</g>')


# ---------- arrows ----------

def arrow(d, dashed=False, both=False):
    add(f'<path d="{d}" fill="none" stroke="#222" stroke-width="2" marker-end="url(#head)"'
        + (' stroke-dasharray="7 5"' if dashed else '')
        + (' marker-start="url(#head)"' if both else '') + '/>')


def label(x, y, *lines):
    # A white box behind the text, so a label that sits on a line stays readable.
    width = max(len(s) for s in lines) * 7.2 + 10
    add(f'<rect x="{x - width / 2}" y="{y - 13}" width="{width}" height="{len(lines) * 15 + 4}" fill="#fff"/>')
    for i, s in enumerate(lines):
        text(x, y + i * 15, s, 12.5, "middle", "bold", "#111")


def build():
    add(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" '
        f'font-family="Helvetica, Arial, sans-serif">')
    add('<defs><marker id="head" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" '
        'orient="auto-start-reverse"><path d="M0 0 L10 5 L0 10 z" fill="#222"/></marker></defs>')
    add(f'<rect width="{W}" height="{H}" fill="#fff"/>')
    text(40, 48, "Dish Reviews: storyboard of screens and flows", 24, weight="bold")

    row1_bottom, row2_top, lane = Y1 + PH, Y2 - 30, 700
    mid = Y1 + 220   # height of the horizontal arrows in row 1

    # Arrows first, so the phones are drawn on top of any line ends.
    arrow(f"M{X(1) + PW} 330 H{X(2)}");                                   label(X(1) + PW + 48, 306, "tap", "Sign In")
    arrow(f"M{X(1) + PW} 930 H{X(1) + PW + 48} V480 H{X(2)}");            label(X(1) + PW + 48, lane + 4, "tap Sign Up")
    arrow(f"M{X(1) + 70} {row1_bottom} V{row2_top}");                     label(X(1) + 70, lane - 8, "tap Create", "account")
    arrow(f"M{X(1) + 180} {row2_top} V{row1_bottom}");                    label(X(1) + 180, lane + 4, "Back")
    arrow(f"M{X(2) + PW} {mid} H{X(3)}");                                 label(X(2) + PW + 48, mid - 24, "tap", "restaurant")
    arrow(f"M{X(3) + PW} {mid} H{X(4)}");                                 label(X(3) + PW + 48, mid - 24, "tap", "dish")
    arrow(f"M{X(5)} {mid} H{X(4) + PW}");                                 label(X(4) + PW + 48, mid - 24, "tap one of", "my reviews")
    arrow(f"M{X(5) + PW} {mid} H{X(6)}", dashed=True);                    label(X(5) + PW + 48, mid - 24, "tap Edit", "Profile")
    arrow(f"M{X(3) + 70} {row1_bottom} V{row2_top}", dashed=True);        label(X(3) + 70, lane + 4, "tap +")
    arrow(f"M{X(4) + 30} {row1_bottom} V{lane} H{X(3) + 170} V{row2_top}", dashed=True)
    label((X(3) + 170 + X(4) + 30) / 2, lane - 10, "tap Edit (creator)")
    arrow(f"M{X(4) + 110} {row1_bottom} V{row2_top}", dashed=True);       label(X(4) + 110, lane + 28, "tap Add /", "Edit Review")
    arrow(f"M{X(4) + 195} {row1_bottom} V{lane} H{X(5) + 110} V{row2_top}", dashed=True)
    label((X(4) + 195 + X(5) + 110) / 2, lane - 10, "tap Add or Replace Photo")
    arrow(f"M{X(2) + 110} {Y1 - 30} V135 H{X(5) + 70} V{Y1 - 30}", both=True)
    label((X(2) + 110 + X(5) + 70) / 2, 127, "tap tab bar: Nearby / Profile")
    arrow(f"M{X(5) + 150} {Y1 - 30} V90 H{X(1) + 110} V{Y1 - 30}")
    label((X(1) + 110 + X(5) + 150) / 2, 82, "tap Sign Out or Delete Account")

    phone(1, Y1, 1, "Sign In", sign_in)
    phone(1, Y2, 2, "Sign Up", sign_up)
    phone(2, Y1, 3, "Nearby", nearby)
    phone(3, Y1, 4, "Restaurant Detail", restaurant)
    phone(4, Y1, 5, "Dish Detail", dish)
    phone(3, Y2, 6, "Add / Edit Dish", dish_form, sheet=True)
    phone(4, Y2, 7, "Add / Edit Review", review_form, sheet=True)
    phone(5, Y2, 8, "Photo Picker", photo_picker, sheet=True)
    phone(5, Y1, 9, "Profile", profile)
    phone(6, Y1, 10, "Edit Profile", edit_profile, sheet=True)

    # Legend, in the empty slot under Edit Profile.
    lx, ly = X(6), Y2 - 30
    add(f'<rect x="{lx}" y="{ly}" width="{PW}" height="230" rx="10" fill="#fafafa" stroke="#999"/>')
    text(lx + 14, ly + 28, "Legend", 15, weight="bold")
    arrow(f"M{lx + 14} {ly + 56} H{lx + 74}")
    text(lx + 14, ly + 78, "Pushes a screen.", 12)
    text(lx + 14, ly + 94, "Back returns.", 12)
    arrow(f"M{lx + 14} {ly + 124} H{lx + 74}", dashed=True)
    text(lx + 14, ly + 146, "Opens a sheet.", 12)
    text(lx + 14, ly + 162, "Save, Cancel, or Done closes it.", 12)
    arrow(f"M{lx + 14} {ly + 190} H{lx + 74}", both=True)
    text(lx + 14, ly + 212, "Switches tab, either way.", 12)
    add('</svg>')


build()
svg = DOCS / "storyboard.svg"
svg.write_text("\n".join(out))
subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                f"--window-size={W},{H}", "--force-device-scale-factor=2",
                f"--screenshot={DOCS / 'storyboard.png'}", svg.as_uri()],
               check=True, stderr=subprocess.DEVNULL)
print("Wrote", svg, "and storyboard.png")
