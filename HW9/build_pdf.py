"""Builds HW9_Screenshots.pdf from screenshots/ (run: python3 build_pdf.py)."""
from pathlib import Path
from reportlab.lib.pagesizes import letter
from reportlab.lib.units import inch
from reportlab.lib.utils import ImageReader
from reportlab.pdfgen import canvas

HERE = Path(__file__).parent
SHOTS = HERE / "screenshots"
W, H = letter
M = 0.6 * inch

# (screen, feature called out, detail)
CAPTIONS = [
    ("signin", "Fake sign in", "Email + password fields; button flips an in-memory flag. \"Sign in with Apple\" is disabled (coming soon)."),
    ("signup", "Sign up mode", "Segmented Picker switches to Sign Up and adds a display-name field."),
    ("explore", "Restaurant list", "Nearby restaurants sorted by mock distance, each showing its top-rated dish."),
    ("filter", "Distance filter", "Picker set to 5 mi: only 4 of 6 restaurants are within range."),
    ("search", "Search bar", "\"ramen\" matches restaurant names, cuisines, and dish names."),
    ("restaurant", "Restaurant detail", "Info header, then dishes ranked by per-dish star average."),
    ("dish", "Per-dish star average", "Average, star breakdown bars, and every review of this dish."),
    ("addreview", "Add review form", "Tappable star picker (@Binding) + text; Save stays disabled until a rating is chosen."),
    ("editreview", "Edit review form", "Opens pre-filled with the user's existing review; one review per user per dish."),
    ("myreviews", "My Reviews", "Every review the signed-in user wrote, newest first."),
    ("profile", "Profile", "User info, review stats, My Reviews list, and Sign Out."),
]
IPAD_PREFIX = {"explore": "Split view on iPad — ", "restaurant": "Split view on iPad — ", "dish": "Three columns on iPad — "}

def caption(c, x, y, width, title, detail):
    c.setFont("Helvetica-Bold", 11); c.drawString(x, y, title)
    c.setFont("Helvetica", 9)
    words, line, yy = detail.split(), "", y - 13
    for w in words:
        if c.stringWidth(line + " " + w, "Helvetica", 9) > width:
            c.drawString(x, yy, line); yy -= 11; line = w
        else:
            line = (line + " " + w).strip()
    c.drawString(x, yy, line)

def section(c, title, sub):
    c.setFont("Helvetica-Bold", 28); c.drawString(M, H - M - 20, title)
    c.setFont("Helvetica", 11); c.drawString(M, H - M - 40, sub)

def draw(c, path, x, y, maxw, maxh):
    img = ImageReader(str(path)); iw, ih = img.getSize()
    s = min(maxw / iw, maxh / ih); w, h = iw * s, ih * s
    c.drawImage(img, x + (maxw - w) / 2, y + (maxh - h), w, h)
    c.setLineWidth(0.5); c.setStrokeGray(0.75); c.rect(x + (maxw - w) / 2, y + (maxh - h), w, h)

c = canvas.Canvas(str(HERE / "HW9_Screenshots.pdf"), pagesize=letter)
c.setTitle("HW9 Screenshots — DishReview SwiftUI Prototype")

# Cover
c.setFont("Helvetica-Bold", 30); c.drawString(M, H - 2 * inch, "DishReview — HW 9")
c.setFont("Helvetica", 14); c.drawString(M, H - 2 * inch - 26, "Frontend-only SwiftUI prototype (mock data, in-memory state)")
c.setFont("Helvetica", 11)
for i, line in enumerate([
    "iPhone: iPhone 17 Pro simulator — TabView (Explore, My Reviews, Profile), NavigationStack per tab.",
    "iPad: iPad Pro 13-inch (M5) simulator, landscape — three-column NavigationSplitView.",
    "Layout chosen at runtime from @Environment(\\.horizontalSizeClass).",
    "Each screen was opened with a launch argument, e.g. `simctl launch <device> edu.is543.DishReview -screen dish`,",
    "and captured with `xcrun simctl io <device> screenshot`.",
]):
    c.drawString(M, H - 3 * inch - i * 18, line)
c.showPage()

# iPhone: 2 per page
section(c, "iPhone", "iPhone 17 Pro · compact width → TabView + NavigationStack")
top = H - M - 60
colw = (W - 2 * M - 0.4 * inch) / 2
for i, (key, title, detail) in enumerate(CAPTIONS):
    slot = i % 2
    if i and slot == 0:
        c.showPage(); top = H - M
    x = M + slot * (colw + 0.4 * inch)
    imgh = top - M - 50
    draw(c, SHOTS / f"iphone_{key}.png", x, M + 50, colw, imgh)
    caption(c, x, M + 36, colw, f"{i+1}. {title}", detail)
c.showPage()

# iPad: 2 per page, stacked
section(c, "iPad", "iPad Pro 13-inch · regular width → NavigationSplitView (sidebar · content · detail)")
top = H - M - 60
for i, (key, title, detail) in enumerate(CAPTIONS):
    slot = i % 2
    if i and slot == 0:
        c.showPage(); top = H - M
    if i == 0 or (slot == 0):
        page_top = top; half = (page_top - M) / 2
    y0 = page_top - (slot + 1) * half
    draw(c, SHOTS / f"ipad_{key}.png", M, y0 + 46, W - 2 * M, half - 56)
    caption(c, M, y0 + 32, W - 2 * M, f"{i+1}. {IPAD_PREFIX.get(key, '')}{title}", detail)
c.showPage()
c.save()
print("wrote HW9_Screenshots.pdf")
