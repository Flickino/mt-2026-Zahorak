"""Generuje SVG návrh hlavného toku STC (Material 3, tmavá téma) na import do Figmy."""
import sys
from xml.sax.saxutils import escape

# Farby z appky (Material 3, seed deepOrange, tmavá téma)
BG = "#1A1110"
SURF = "#271D1B"
SURF2 = "#3A2E2B"
PRI = "#FFB4A1"
ONPRI = "#561F0F"
TXT = "#F1DFDA"
TXT2 = "#D8C2BD"
OUT = "#A08C87"
ERR = "#B3261E"
PAGE = "#F4F1EF"

W, H = 360, 780  # obrazovka
GAP = 150
X0, Y0 = 60, 170

out = []
def a(s): out.append(s)
def rect(x, y, w, h, fill, r=0, stroke=None, sw=1, name=None):
    extra = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
    nm = f' id="{escape(name)}"' if name else ""
    a(f'<rect{nm} x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"{extra}/>')
def text(x, y, s, size=14, fill=TXT, weight=400, anchor="start"):
    a(f'<text x="{x}" y="{y}" font-family="Roboto, Helvetica, Arial, sans-serif" font-size="{size}" font-weight="{weight}" '
      f'fill="{fill}" text-anchor="{anchor}">{escape(s)}</text>')
def line(x1, y1, x2, y2, stroke, w=2):
    a(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{stroke}" stroke-width="{w}" stroke-linecap="round"/>')
def circle(cx, cy, r, fill, stroke=None):
    extra = f' stroke="{stroke}" stroke-width="2"' if stroke else ""
    a(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}"{extra}/>')
def group(name): a(f'<g id="{escape(name)}">')
def end(): a('</g>')

def phone(x, title, back=False):
    rect(x, Y0, W, H, BG, 28, stroke="#000", sw=6)
    text(x + 24, Y0 + 30, "9:41", 13, TXT, 500)
    if back:
        text(x + 22, Y0 + 92, "←", 24, TXT)
        text(x + 64, Y0 + 92, title, 22, TXT)
    else:
        text(x + 20, Y0 + 92, title, 22, TXT)

def navbar(x, sel):
    y = Y0 + H - 84
    r = 25  # spodné rohy ako rám telefónu
    a(f'<path d="M{x},{y} H{x+W} V{y+84-r} Q{x+W},{y+84} {x+W-r},{y+84} H{x+r} Q{x},{y+84} {x},{y+84-r} Z" fill="{SURF}"/>')
    for i, lab in enumerate(["Tréning", "História", "Nastavenia"]):
        cx = x + 60 + i * 120
        if i == sel:
            rect(cx - 32, y + 12, 64, 32, SURF2, 16)
        circle(cx, y + 28, 9, "none", stroke=TXT if i == sel else TXT2)
        text(cx, y + 64, lab, 12, TXT if i == sel else TXT2, 500 if i == sel else 400, "middle")

def filled_button(x, y, w, label, h=52):
    rect(x, y, w, h, PRI, h / 2)
    text(x + w / 2, y + h / 2 + 6, label, 16, ONPRI, 500, "middle")

def outlined_button(x, y, w, label, h=52):
    rect(x, y, w, h, "none", h / 2, stroke=OUT)
    text(x + w / 2, y + h / 2 + 6, label, 16, PRI, 500, "middle")

def switch_row(x, y, label, on=True):
    text(x + 20, y + 6, label, 16, TXT)
    rect(x + W - 72, y - 14, 52, 32, PRI if on else SURF2, 16)
    circle(x + W - 36 if on else x + W - 56, y + 2, 12, ONPRI if on else OUT)

def arrow(x1, x2, y, label, sub=None):
    line(x1 + 10, y, x2 - 14, y, "#6B4F47", 3)
    a(f'<path d="M{x2-14},{y-9} L{x2-2},{y} L{x2-14},{y+9} Z" fill="#6B4F47"/>')
    rect((x1 + x2) / 2 - 62, y - 44, 124, 30, "#FFFFFF", 15, stroke="#6B4F47")
    text((x1 + x2) / 2, y - 24, label, 13, "#3B2A26", 500, "middle")
    if sub:
        text((x1 + x2) / 2, y + 26, sub, 12, "#6B4F47", 400, "middle")

xs = [X0 + i * (W + GAP) for i in range(5)]
TOTAL_W = xs[-1] + W + X0
TOTAL_H = Y0 + H + 150

a(f'<svg xmlns="http://www.w3.org/2000/svg" width="{TOTAL_W}" height="{TOTAL_H}" viewBox="0 0 {TOTAL_W} {TOTAL_H}">')
rect(0, 0, TOTAL_W, TOTAL_H, PAGE)
text(X0, 70, "STC – Smart Training Coach · hlavný tok", 34, "#2B1D1A", 700)
text(X0, 110, "Material Design 3 · tmavá téma (seed deepOrange) · Android · návrh U2 vytvorený dodatočne 18. 12. 2026", 17, "#6B4F47")
for x, name in zip(xs, ["1 Domov", "2 Nový tréning", "3 Tréning", "4 Výsledok", "5 História"]):
    text(x, Y0 - 16, name, 16, "#2B1D1A", 700)

# 1 Domov
group("1 Domov"); x = xs[0]
phone(x, "STC")
text(x + 20, Y0 + 140, "Smart Training Coach", 22, TXT, 500)
text(x + 20, Y0 + 166, "Kamera sleduje tvoje kliky, počíta ich", 14, TXT2)
text(x + 20, Y0 + 186, "a hlasom ťa upozorní na chyby.", 14, TXT2)
rect(x + 16, Y0 + 210, W - 32, 140, SURF, 16)
text(x + 32, Y0 + 240, "Dnes", 16, TXT, 500)
text(x + 32, Y0 + 284, "12 / 30 klikov", 30, TXT)
rect(x + 32, Y0 + 302, W - 64, 6, SURF2, 3); rect(x + 32, Y0 + 302, (W - 64) * 0.4, 6, PRI, 3)
text(x + 32, Y0 + 334, "Do denného cieľa ti chýba 18 klikov.", 13, TXT2)
for i, (v, l) in enumerate([("42", "Tento týždeň"), ("15", "Rekord"), ("6", "Tréningy")]):
    cx = x + 16 + i * 112
    rect(cx, Y0 + 366, 104, 96, SURF, 14)
    text(cx + 52, Y0 + 412, v, 28, TXT, 400, "middle")
    text(cx + 52, Y0 + 440, l, 12, TXT2, 400, "middle")
filled_button(x + 16, Y0 + 500, W - 32, "▶  Začať tréning", 60)
navbar(x, 0); end()

# 2 Nový tréning
group("2 Nový tréning"); x = xs[1]
phone(x, "Nový tréning", back=True)
text(x + W / 2, Y0 + 150, "Koľko klikov?", 18, TXT, 500, "middle")
circle(x + 90, Y0 + 210, 26, SURF2); text(x + 90, Y0 + 219, "−", 26, TXT, 400, "middle")
text(x + W / 2, Y0 + 228, "10", 56, TXT, 400, "middle")
circle(x + W - 90, Y0 + 210, 26, SURF2); text(x + W - 90, Y0 + 219, "+", 26, TXT, 400, "middle")
for i, n in enumerate(["5", "10", "15", "20", "30"]):
    cx = x + 28 + i * 62
    sel = n == "10"
    rect(cx, Y0 + 270, 54, 34, SURF2 if sel else "none", 8, stroke=None if sel else OUT)
    text(cx + 27, Y0 + 293, n, 14, TXT, 500 if sel else 400, "middle")
switch_row(x, Y0 + 350, "Počítať nahlas")
switch_row(x, Y0 + 410, "Upozorňovať na chyby formy")
rect(x + 16, Y0 + 450, W - 32, 72, SURF, 14)
text(x + 36, Y0 + 480, "Ako postaviť telefón", 16, TXT)
text(x + 36, Y0 + 502, "Aby kamera videla celé telo", 13, TXT2)
text(x + W - 36, Y0 + 494, "›", 24, TXT2, 400, "middle")
filled_button(x + 16, Y0 + H - 90, W - 32, "Štart", 56)
end()

# 3 Tréning
group("3 Tréning"); x = xs[2]
phone(x, "Tréning", back=True)
rect(x + 16, Y0 + 120, W - 32, 330, "#3D4A3A", 18, name="Náhľad kamery")
# kostra tela v polohe kliku
pts = {"hlava": (x + 92, Y0 + 300), "rameno": (x + 112, Y0 + 316), "lakeť": (x + 118, Y0 + 356),
       "zápästie": (x + 112, Y0 + 392), "bok": (x + 200, Y0 + 336), "koleno": (x + 256, Y0 + 350), "členok": (x + 306, Y0 + 362)}
for p, q in [("rameno", "lakeť"), ("lakeť", "zápästie"), ("rameno", "bok"), ("bok", "koleno"), ("koleno", "členok")]:
    line(*pts[p], *pts[q], "#7CFFB2", 4)
circle(*pts["hlava"], 14, "none", stroke="#7CFFB2")
for p in pts.values(): circle(*p, 4, "#FFFFFF")
rect(x + 28, Y0 + 132, 190, 30, "#000000AA".replace("AA", ""), 8)
text(x + 40, Y0 + 152, "Lakeť 92° · boky +24°", 13, "#FFFFFF")
text(x + W - 36, Y0 + 200, "7", 64, "#FFFFFF", 700, "end")
rect(x + 28, Y0 + 396, W - 56, 42, ERR, 10)
text(x + 44, Y0 + 423, "Prepadnuté boky – zdvihni boky", 15, "#FFFFFF", 500)
rect(x + 16, Y0 + 470, W - 32, 8, SURF2, 4); rect(x + 16, Y0 + 470, (W - 32) * 0.7, 8, PRI, 4)
text(x + 16, Y0 + 506, "Čas 0:42", 16, TXT)
text(x + W - 16, Y0 + 506, "7 / 10", 16, TXT, 400, "end")
rect(x + 16, Y0 + 530, W - 32, 84, SURF2, 16)
text(x + 36, Y0 + 564, "Prepadnuté boky", 18, TXT)
text(x + 36, Y0 + 590, "Zdvihni boky, telo drž rovno.", 14, TXT2)
outlined_button(x + 16, Y0 + H - 90, W - 32, "Ukončiť tréning", 56)
end()

# 4 Výsledok
group("4 Výsledok"); x = xs[3]
phone(x, "Výsledok", back=True)
circle(x + W / 2, Y0 + 180, 44, SURF2)
cx, cy = x + W / 2, Y0 + 180
a(f'<path d="M{cx-18},{cy-22} H{cx+18} V{cy-6} Q{cx+18},{cy+10} {cx},{cy+12} Q{cx-18},{cy+10} {cx-18},{cy-6} Z" fill="{PRI}"/>')
rect(cx - 3, cy + 12, 6, 10, PRI); rect(cx - 14, cy + 22, 28, 6, PRI, 2)
text(x + W / 2, Y0 + 266, "Cieľ splnený!", 24, TXT, 400, "middle")
rect(x + 16, Y0 + 296, W - 32, 256, SURF, 16)
rows = [("Kliky", "10 / 10"), ("Čas", "1:12")]
for i, (k, v) in enumerate(rows):
    yy = Y0 + 334 + i * 44
    text(x + 36, yy, k, 15, TXT2); text(x + W - 36, yy, v, 15, TXT, 500, "end")
line(x + 36, Y0 + 412, x + W - 36, Y0 + 412, SURF2, 1)
text(x + 36, Y0 + 444, "Chyby formy", 16, TXT, 500)
for i, (k, v) in enumerate([("Prepadnuté boky", "2×"), ("Málo dole", "1×")]):
    yy = Y0 + 478 + i * 36
    text(x + 36, yy, k, 15, TXT2); text(x + W - 36, yy, v, 15, TXT, 500, "end")
outlined_button(x + 16, Y0 + H - 90, (W - 44) / 2, "Zahodiť", 56)
filled_button(x + 28 + (W - 44) / 2, Y0 + H - 90, (W - 44) / 2, "Uložiť", 56)
end()

# 5 História
group("5 História"); x = xs[4]
phone(x, "História")
items = [("Dnes 18:20", "10 klikov · 2 chyby formy"), ("Včera 19:05", "15 klikov · bez chýb"),
         ("Po 16. 12. 07:30", "8 klikov · 1 chyba formy"), ("Ne 15. 12. 20:10", "12 klikov · bez chýb")]
for i, (t, s) in enumerate(items):
    yy = Y0 + 126 + i * 84
    circle(x + 44, yy + 32, 20, SURF2); text(x + 44, yy + 38, str([10, 15, 8, 12][i]), 14, TXT, 500, "middle")
    text(x + 80, yy + 26, t, 16, TXT)
    text(x + 80, yy + 48, s, 13, TXT2)
    text(x + W - 28, yy + 38, "›", 24, TXT2, 400, "middle")
    if i < 3: line(x + 80, yy + 74, x + W - 16, yy + 74, SURF2, 1)
text(x + W / 2, Y0 + 520, "Prázdny stav: „Zatiaľ žiadny tréning“", 12, OUT, 400, "middle")
navbar(x, 1); end()

# Tok
ay = Y0 + H / 2
arrow(xs[0] + W, xs[1], ay, "Začať tréning")
arrow(xs[1] + W, xs[2], ay, "Štart", "povolenie kamery")
arrow(xs[2] + W, xs[3], ay, "cieľ / Ukončiť")
arrow(xs[3] + W, xs[4], ay, "Uložiť", "→ História (lišta)")
text(X0, Y0 + H + 70, "Ďalšie obrazovky v appke: Ako postaviť telefón (z Nového tréningu), Detail tréningu (z Histórie), "
     "Nastavenia a Zamknuté aplikácie (dolná lišta).", 15, "#6B4F47")
a('</svg>')
open(sys.argv[1], "w", encoding="utf-8").write("\n".join(out))
