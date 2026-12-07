"""Gera logo, banner, prints e GIF demonstrativo do ARA 311.

Uso:  python tools/generate_assets.py
Requer Pillow (apenas para gerar os assets; o agente em si não precisa dele).
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
ASSETS.mkdir(exist_ok=True)

BG = (6, 19, 13)
CARD = (14, 36, 26)
LINE = (31, 77, 54)
TEXT = (242, 255, 247)
MUTED = (169, 214, 189)
GREEN = (34, 197, 94)
MINT = (74, 222, 128)
GOLD = (245, 197, 66)
DARK = (5, 46, 22)

FONT_DIR = Path("/usr/share/fonts/truetype/dejavu")


def font(size: int, bold: bool = False, mono: bool = False) -> ImageFont.FreeTypeFont:
    name = ("DejaVuSansMono" if mono else "DejaVuSans") + ("-Bold" if bold else "") + ".ttf"
    return ImageFont.truetype(str(FONT_DIR / name), size)


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(size, stops=(MINT, GREEN, GOLD)) -> Image.Image:
    width, height = size
    img = Image.new("RGB", size)
    px = img.load()
    for y in range(height):
        for x in range(width):
            t = (x / max(width - 1, 1) + y / max(height - 1, 1)) / 2
            if t < 0.5:
                px[x, y] = lerp(stops[0], stops[1], t * 2)
            else:
                px[x, y] = lerp(stops[1], stops[2], (t - 0.5) * 2)
    return img


def rounded_gradient(size, radius) -> Image.Image:
    base = gradient(size).convert("RGBA")
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius, fill=255)
    base.putalpha(mask)
    return base


def glow_background(size) -> Image.Image:
    img = Image.new("RGB", size, BG)
    glow = Image.new("RGB", size, (0, 0, 0))
    draw = ImageDraw.Draw(glow)
    draw.ellipse([-220, -260, 620, 420], fill=(16, 90, 45))
    draw.ellipse([size[0] - 560, -240, size[0] + 240, 420], fill=(90, 70, 10))
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    return Image.blend(img, Image.blend(img, glow, 0.85), 0.9)


def draw_logo(size: int = 1024) -> Image.Image:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    tile = rounded_gradient((size, size), int(size * 0.23))
    img.alpha_composite(tile)
    draw = ImageDraw.Draw(img)
    white = (255, 255, 255, 255)
    # moeda dourada com cifrão
    cx, cy, r = size / 2, size * 0.42, size * 0.27
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(245, 197, 66, 255),
                 outline=(255, 255, 255, 255), width=max(6, int(size * 0.012)))
    draw.ellipse([cx - r * 0.82, cy - r * 0.82, cx + r * 0.82, cy + r * 0.82],
                 outline=(180, 140, 20, 255), width=max(4, int(size * 0.008)))
    f = font(int(size * 0.38), bold=True)
    draw.text((cx, cy), "$", font=f, fill=DARK + (255,), anchor="mm")
    f2 = font(int(size * 0.115), bold=True)
    draw.text((size / 2, size * 0.865), "ARA 311", font=f2, fill=white, anchor="mm")
    return img


def save_logo() -> None:
    draw_logo(1024).save(ASSETS / "logo.png")
    (ASSETS / "logo.svg").write_text(
        """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#4ade80"/><stop offset=".55" stop-color="#22c55e"/>
    <stop offset="1" stop-color="#f5c542"/></linearGradient></defs>
  <rect width="1024" height="1024" rx="235" fill="url(#g)"/>
  <circle cx="512" cy="430" r="276" fill="#f5c542" stroke="#ffffff" stroke-width="12"/>
  <circle cx="512" cy="430" r="226" fill="none" stroke="#b48c14" stroke-width="8"/>
  <text x="512" y="570" text-anchor="middle" font-family="Arial,sans-serif" font-size="390" font-weight="bold" fill="#052e16">$</text>
  <text x="512" y="905" text-anchor="middle" font-family="Arial,sans-serif" font-size="118" font-weight="bold" fill="#ffffff">ARA 311</text>
</svg>
""",
        encoding="utf-8",
    )


def save_banner() -> None:
    img = glow_background((1600, 520))
    draw = ImageDraw.Draw(img)
    img.paste(draw_logo(340), (90, 90), draw_logo(340))
    draw.text((500, 118), "ARA 311", font=font(104, bold=True), fill=TEXT)
    draw.text((504, 246), "Um agente com uma função específica:", font=font(38), fill=MUTED)
    draw.text((504, 300), "matemática financeira em Ruby, passo a passo.", font=font(38, bold=True), fill=MINT)
    chips = ["juros", "parcelas", "VPL · TIR", "investimentos", "taxas"]
    x = 504
    for chip in chips:
        w = draw.textlength(chip, font=font(26, bold=True)) + 42
        draw.rounded_rectangle([x, 392, x + w, 452], 30, outline=LINE, width=2, fill=CARD)
        draw.text((x + w / 2, 422), chip, font=font(26, bold=True), fill=TEXT, anchor="mm")
        x += w + 16
    img.save(ASSETS / "banner.png")


def browser_frame(title: str) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = glow_background((1400, 900))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle([60, 50, 1340, 850], 28, fill=(8, 26, 17), outline=LINE, width=2)
    for i, color in enumerate([(255, 95, 86), (255, 189, 46), (39, 201, 63)]):
        draw.ellipse([92 + i * 34, 82, 112 + i * 34, 102], fill=color)
    draw.rounded_rectangle([220, 74, 820, 110], 18, fill=CARD)
    draw.text((244, 92), title, font=font(20, mono=True), fill=MUTED, anchor="lm")
    return img, draw


def save_screenshot_web() -> None:
    img, draw = browser_frame("127.0.0.1:3110")
    logo = draw_logo(92)
    img.paste(logo, (130, 160), logo)
    draw.text((130, 286), "ARA 311", font=font(64, bold=True), fill=TEXT)
    draw.text((132, 366), "Matemática financeira em Ruby, passo a passo.", font=font(28), fill=MUTED)
    draw.rounded_rectangle([130, 430, 1270, 790], 26, fill=CARD, outline=LINE, width=2)
    draw.rounded_rectangle([165, 465, 1010, 535], 18, fill=(8, 26, 17), outline=GREEN, width=2)
    draw.text((190, 500), "montante de 1000 a 1% ao mês por 12 meses", font=font(30, mono=True), fill=TEXT, anchor="lm")
    draw.rounded_rectangle([1030, 465, 1235, 535], 18, fill=GREEN)
    draw.text((1132, 500), "Resolver", font=font(28, bold=True), fill=DARK, anchor="mm")
    draw.text((165, 575), "MONTANTE (JUROS COMPOSTOS)", font=font(21, bold=True), fill=MINT)
    draw.text((165, 612), "R$ 1.126,83", font=font(54, bold=True), fill=TEXT)
    draw.text((165, 692), "1. M = C(1 + i)^n", font=font(27), fill=MUTED)
    draw.text((165, 734), "2. M = 1000 · (1 + 1%)^12 = R$ 1.126,83", font=font(27), fill=MUTED)
    img.save(ASSETS / "screenshot-web.png")


def save_screenshot_cli() -> None:
    img, draw = browser_frame("terminal — ara311")
    lines = [
        ("$ ara311 \"parcela de 10000 em 12 vezes a 2% ao mês\"", MINT, True),
        ("", TEXT, False),
        ("ARA 311 · Parcela (tabela Price)", TEXT, True),
        ("  Entrada  : PV = R$ 10.000,00, i = 2,00% a.m., n = 12 parcelas", MUTED, False),
        ("  Resultado: R$ 945,60 por mês", GOLD, True),
        ("  Passo a passo:", MUTED, False),
        ("    1. PMT = PV · i / (1 − (1+i)^−n).", MUTED, False),
        ("    2. PMT = R$ 945,60.", MUTED, False),
        ("    3. Total pago: R$ 11.347,15; juros: R$ 1.347,15.", MUTED, False),
        ("  LaTeX    : PMT = \\frac{10000 \\cdot 0,02}{1 - (1 + 0,02)^{-12}}", GOLD, False),
        ("$ ara311 \"VPL com taxa de 10% e fluxo -1000, 300, 400, 500\"", MINT, True),
        ("  Resultado: R$ -21,04 — projeto inviável (VPL < 0)", GOLD, True),
    ]
    y = 175
    for text, color, bold in lines:
        draw.text((120, y), text, font=font(30, bold=bold, mono=True), fill=color)
        y += 48
    img.save(ASSETS / "screenshot-cli.png")


def save_screenshot_stats() -> None:
    """Evolução de um investimento: R$ 1.000 iniciais + R$ 500/mês a 0,8% a.m."""
    img = glow_background((1400, 900))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle([60, 50, 1340, 850], 28, fill=(8, 26, 17), outline=LINE, width=2)
    draw.text((120, 96), "Investimento: R$ 1.000 + R$ 500/mês a 0,8% a.m.",
              font=font(34, bold=True), fill=TEXT)
    draw.text((122, 146), "evolução em 24 meses, com aportes vs. sem aportes",
              font=font(26), fill=MUTED)

    # séries
    com, sem = [1000.0], [1000.0]
    for _ in range(24):
        com.append(com[-1] * 1.008 + 500)
        sem.append(sem[-1] * 1.008)
    max_v = max(com) * 1.08

    left, top, right, bottom = 150, 210, 1250, 700
    for i in range(6):
        y = top + i * (bottom - top) / 5
        draw.line([left, y, right, y], fill=(31, 77, 54), width=1)
        valor = max_v * (1 - i / 5)
        draw.text((left - 14, y), f"R$ {valor:,.0f}".replace(",", "."), font=font(22), fill=MUTED, anchor="rm")
    for mes in (0, 6, 12, 18, 24):
        x = left + mes / 24 * (right - left)
        draw.text((x, bottom + 14), f"{mes}", font=font(22), fill=MUTED, anchor="ma")
    draw.text((left + (right - left) / 2, bottom + 52), "meses", font=font(22), fill=MUTED, anchor="ma")

    def pt(mes, valor):
        return (left + mes / 24 * (right - left), bottom - valor / max_v * (bottom - top))

    # área sob a curva com aportes
    area = [pt(m, v) for m, v in enumerate(com)] + [pt(24, 0), pt(0, 0)]
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(overlay).polygon(area, fill=(74, 222, 128, 45))
    img.paste(Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB"), (0, 0))
    draw = ImageDraw.Draw(img)
    draw.line([pt(m, v) for m, v in enumerate(sem)], fill=GOLD, width=5, joint="curve")
    draw.line([pt(m, v) for m, v in enumerate(com)], fill=MINT, width=6, joint="curve")
    draw.ellipse([pt(24, com[-1])[0] - 9, pt(24, com[-1])[1] - 9,
                  pt(24, com[-1])[0] + 9, pt(24, com[-1])[1] + 9], fill=MINT)
    draw.ellipse([pt(24, sem[-1])[0] - 9, pt(24, sem[-1])[1] - 9,
                  pt(24, sem[-1])[0] + 9, pt(24, sem[-1])[1] + 9], fill=GOLD)
    draw.text((pt(24, com[-1])[0] - 16, pt(24, com[-1])[1] - 34), "R$ 14.382,32",
              font=font(30, bold=True), fill=MINT, anchor="rm")
    draw.text((pt(24, sem[-1])[0] - 16, pt(24, sem[-1])[1] - 36), "R$ 1.210,75",
              font=font(30, bold=True), fill=GOLD, anchor="rm")
    draw.rounded_rectangle([150, 770, 1250, 820], 14, fill=CARD, outline=LINE)
    draw.line([180, 795, 235, 795], fill=MINT, width=6)
    draw.text((248, 795), "com aportes", font=font(26, bold=True), fill=TEXT, anchor="lm")
    draw.line([520, 795, 575, 795], fill=GOLD, width=6)
    draw.text((588, 795), "sem aportes", font=font(26, bold=True), fill=TEXT, anchor="lm")
    img.save(ASSETS / "screenshot-stats.png")


def save_demo_gif() -> None:
    prompt = "montante de 1000 a 1% ao mês por 12 meses"
    frames: list[Image.Image] = []
    total = 42
    for frame_no in range(total):
        img = glow_background((960, 540))
        draw = ImageDraw.Draw(img)
        logo = draw_logo(72)
        img.paste(logo, (56, 44), logo)
        draw.text((148, 58), "ARA 311", font=font(42, bold=True), fill=TEXT)
        draw.text((150, 108), "matemática financeira em Ruby", font=font(21), fill=MUTED)
        draw.rounded_rectangle([56, 168, 904, 486], 24, fill=CARD, outline=LINE, width=2)
        draw.rounded_rectangle([86, 198, 744, 262], 16, fill=(8, 26, 17), outline=GREEN, width=2)
        typed = prompt[: max(0, int(len(prompt) * min(frame_no, 20) / 20))]
        cursor = "▌" if frame_no < 22 and frame_no % 2 == 0 else ""
        draw.text((108, 230), typed + cursor, font=font(25, mono=True), fill=TEXT, anchor="lm")
        draw.rounded_rectangle([762, 198, 874, 262], 16, fill=GREEN)
        draw.text((818, 230), "Resolver", font=font(22, bold=True), fill=DARK, anchor="mm")
        if frame_no >= 24:
            draw.text((86, 292), "MONTANTE (JUROS COMPOSTOS)", font=font(18, bold=True), fill=MINT)
        if frame_no >= 27:
            draw.text((86, 330), "R$ 1.126,83", font=font(36, bold=True), fill=GOLD)
        if frame_no >= 31:
            draw.text((86, 404), "M = C(1 + i)^n = 1000 · 1,01^12", font=font(24), fill=MUTED)
        if frame_no >= 35:
            draw.text((86, 442), "Juros: R$ 126,83 em 12 meses.", font=font(24), fill=MUTED)
        frames.append(img)
    frames[0].save(
        ASSETS / "demo.gif", save_all=True, append_images=frames[1:],
        duration=95, loop=0, optimize=True,
    )


if __name__ == "__main__":
    save_logo()
    save_banner()
    save_screenshot_web()
    save_screenshot_cli()
    save_screenshot_stats()
    save_demo_gif()
    print(f"Assets gerados em {ASSETS}")
