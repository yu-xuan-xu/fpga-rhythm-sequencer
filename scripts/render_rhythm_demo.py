import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TRACE = Path("sim_build/demo/frames.json")
OUTPUT = Path("demo/rhythm_demo.gif")
SEGMENTS = (
    (5, 0, 25, 0),
    (30, 5, 30, 24),
    (30, 32, 30, 51),
    (5, 56, 25, 56),
    (0, 32, 0, 51),
    (0, 5, 0, 24),
    (5, 28, 25, 28),
)


def font(size):
    for family in (
        "Helvetica.ttc",
        "Arial.ttf",
        "LiberationSans-Regular.ttf",
        "DejaVuSans.ttf",
    ):
        try:
            return ImageFont.truetype(family, size)
        except OSError:
            continue
    return ImageFont.load_default(size=size)


def draw_digit(draw, x, y, value):
    for bit, (x1, y1, x2, y2) in enumerate(SEGMENTS):
        ink = 22 if value & (1 << bit) else 216
        draw.line((x + x1, y + y1, x + x2, y + y2), fill=ink, width=5)
    ink = 22 if value & 0x80 else 216
    draw.ellipse((x + 37, y + 51, x + 42, y + 56), fill=ink)


def render(record, title, body, small):
    image = Image.new("L", (784, 256), 255)
    draw = ImageDraw.Draw(image)
    draw.text((26, 18), "FPGA Rhythm Sequencer", font=title, fill=22)
    draw.text((758, 24), "RTL simulation", font=small, fill=90, anchor="ra")
    draw.text((26, 57), record["caption"], font=body, fill=22)

    draw.rectangle((26, 93, 515, 183), fill=246, outline=112)
    for index, value in enumerate(record["segments"]):
        draw_digit(draw, 41 + index * 59, 109, value)
    draw.text((42, 194), "Tempo", font=small, fill=85)
    draw.text((222, 194), "Meter code", font=small, fill=85)
    draw.text((302, 194), "Beat display", font=small, fill=85)
    draw.text(
        (26, 221),
        f"{record['bpm']} BPM    {record['beats']}/4    {record['state']}",
        font=body,
        fill=22,
    )

    for index, kind in enumerate(record["pattern"]):
        y = 93 + index * 36
        active = index == record["active"]
        draw.rectangle((543, y, 758, y + 29), fill=229 if active else 255, outline=112)
        draw.text((554, y + 6), f"Beat {index + 1}", font=small, fill=22)
        draw.text((746, y + 6), kind, font=small, fill=22, anchor="ra")
    return image


def main():
    records = json.loads(TRACE.read_text())
    playback = [record for record in records if record["state"] == "Playing"]
    records += playback
    fonts = font(28), font(18), font(15)
    frames = [render(record, *fonts) for record in records]
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    frames[0].save(
        OUTPUT,
        save_all=True,
        append_images=frames[1:],
        duration=[record["duration_ms"] for record in records],
        loop=0,
        disposal=2,
    )
    print(OUTPUT)


if __name__ == "__main__":
    main()
