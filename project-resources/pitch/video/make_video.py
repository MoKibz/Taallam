#!/usr/bin/env python3
"""Ta'allam short film. 1920x1080, 30 fps, silent.

Run:  python3 make_video.py            (writes taallam-film.mp4)
      python3 make_video.py --sheet    (also writes check.jpg, one picture every 1.5 s)

Needs: Python 3 with Pillow, and ffmpeg on the PATH.
Every picture of the app is a real screenshot from assets/, only scaled.
No Arabic or Quran text is typed or drawn by this script.
"""
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(HERE, "assets")
W, H, FPS = 1920, 1080, 30
BLACK = (17, 17, 17)
WHITE = (255, 255, 255)
GREY = (170, 170, 170)
RUST = (150, 66, 10)     # #96420A
GOLD = (227, 166, 59)    # #E3A63B
FONT = "/System/Library/Fonts/Avenir Next.ttc"
BOLD, DEMI, MED, REG = 0, 2, 5, 7


def font(size, idx=DEMI):
    return ImageFont.truetype(FONT, size, index=idx)


def ease(x):
    x = max(0.0, min(1.0, x))
    return 1 - (1 - x) ** 3


def text_layer(lines, size, idx=DEMI, gap=1.22, align="center"):
    """lines: list of lines; a line is a list of (text, colour) runs."""
    f = font(size, idx)
    lh = int(size * gap)
    widths = [sum(f.getlength(t) for t, _ in ln) for ln in lines]
    w = int(max(widths)) + 8
    im = Image.new("RGBA", (w, lh * len(lines) + size // 3), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i, ln in enumerate(lines):
        x = (w - widths[i]) / 2 if align == "center" else 0
        for t, c in ln:
            d.text((x, i * lh), t, font=f, fill=c)
            x += f.getlength(t)
    return im


def logo_badge(d):
    """Logo on a white disc, as in the deck."""
    s = 4
    im = Image.new("RGBA", (d * s, d * s), (0, 0, 0, 0))
    ImageDraw.Draw(im).ellipse([0, 0, d * s - 1, d * s - 1], fill=WHITE)
    im = im.resize((d, d), Image.LANCZOS)
    lg = Image.open(os.path.join(A, "logo.png")).convert("RGBA")
    k = int(d * 0.74)
    lg = lg.resize((k, k), Image.LANCZOS)
    im.alpha_composite(lg, ((d - k) // 2, (d - k) // 2))
    return im


def days_layer():
    names = ["Sat", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri"]
    r, step, s = 34, 104, 3
    w, h = step * 6 + r * 2 + 8, r * 2 + 70
    im = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i in range(7):
        cx = (4 + r + i * step) * s
        box = [cx - r * s, 4 * s, cx + r * s, (4 + 2 * r) * s]
        if i < 2:
            d.ellipse(box, fill=GOLD)
        else:
            d.ellipse(box, outline=GREY, width=3 * s)
    im = im.resize((w, h), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    for i, n in enumerate(names):
        f = font(24, BOLD if i < 2 else REG)
        cx = 4 + r + i * step
        d.text((cx - f.getlength(n) / 2, 2 * r + 22), n, font=f, fill=WHITE if i < 2 else GREY)
    return im


def shot(name, height):
    im = Image.open(os.path.join(A, name)).convert("RGBA")
    return im.resize((round(im.width * height / im.height), height), Image.LANCZOS)


class El:
    """One thing on screen: fades and drifts in at t_in, optional slow push."""

    def __init__(self, im, cx, cy, t_in=0.0, push=0.0, rise=26, dur=0.7):
        self.im, self.cx, self.cy = im, cx, cy
        self.t_in, self.push, self.rise, self.dur = t_in, push, rise, dur

    def draw(self, frame, t, total):
        a = ease((t - self.t_in) / self.dur)
        if a <= 0:
            return
        im = self.im
        if self.push:
            k = 1 + self.push * (t / total)
            im = im.resize((round(im.width * k), round(im.height * k)), Image.BICUBIC)
        if a < 1:
            im = im.copy()
            im.putalpha(im.getchannel("A").point(lambda v: int(v * a)))
        x = round(self.cx - im.width / 2)
        y = round(self.cy - im.height / 2 + (1 - a) * self.rise)
        frame.alpha_composite(im, (x, y))


def scenes():
    S = []
    cx, cy = W // 2, H // 2

    # 1 logo
    S.append((4.0, [
        El(logo_badge(250), cx, 400, 0.2, rise=0, dur=1.0),
        El(text_layer([[("Ta’allam", WHITE)]], 150, BOLD), cx, 690, 0.7),
    ]))

    # 2 the problem
    S.append((4.5, [
        El(text_layer([[("Madrasa is ", WHITE), ("Saturday and Sunday", GOLD), (".", WHITE)]], 84), cx, 440, 0.2),
        El(days_layer(), cx, 660, 0.9),
    ]))
    S.append((4.5, [
        El(text_layer([[("5 days", GOLD)]], 260, BOLD), cx, 440, 0.2),
        El(text_layer([[("between lessons, every week.", WHITE)]], 62, MED), cx, 690, 0.9),
    ]))
    S.append((4.5, [
        El(text_layer([[("Families ", WHITE), ("do not know which words", GOLD)],
                       [("to practise.", WHITE)]], 92), cx, cy, 0.2),
    ]))

    # 3 the answer
    S.append((4.5, [
        El(logo_badge(120), cx, 300, 0.2, rise=0),
        El(text_layer([[("Ta’allam carries the teacher’s", WHITE)],
                       [("corrections home", GOLD), (".", WHITE)]], 96), cx, 590, 0.5),
    ]))

    # 4 the app (real screenshots)
    def app(img_els, label, lines, secs):
        cap = text_layer(lines, 58, DEMI, align="left")
        lab = text_layer([[(label, GOLD)]], 30, BOLD, align="left")
        return (secs, img_els + [
            El(lab, 110 + lab.width / 2, cy - cap.height / 2 - 40, 0.5),
            El(cap, 110 + cap.width / 2, cy + 30, 0.7),
        ])

    tw = 1245
    S.append(app([El(shot("teacher-register.png", 880), tw, cy, 0.2, push=0.03)],
                 "IN THE MADRASA OR MAKTAB",
                 [[("The teacher takes", WHITE)], [("the register", WHITE)]], 4.5))
    S.append(app([El(shot("teacher-in-person-mark.png", 880), tw, cy, 0.2, push=0.03)],
                 "IN THE MADRASA OR MAKTAB",
                 [[("and marks the", WHITE)], [("exact words", GOLD), (" a pupil", WHITE)],
                  [("misreads.", WHITE)]], 5.5))
    S.append(app([El(shot("teacher-approved-update.png", 880), tw, cy, 0.2, push=0.03)],
                 "THE TEACHER’S UPDATE",
                 [[("The parent gets", WHITE)], [("the teacher’s", WHITE)], [("update.", WHITE)]], 4.5))
    S.append(app([El(shot("cut-student-quran-homework.png", 900), 1090, cy, 0.2, push=0.02),
                  El(shot("cut-parent-simple-update.png", 900), 1540, cy, 0.5, push=0.02)],
                 "AT HOME",
                 [[("The pupil practises", WHITE)], [("those words.", WHITE)]], 5.0))

    # 5 to 7
    S.append((4.5, [
        El(text_layer([[("One pupil record", GOLD), (" that moves", WHITE)],
                       [("with the child to any teacher.", WHITE)]], 92), cx, cy, 0.2),
    ]))
    S.append((4.5, [
        El(text_layer([[("For ", WHITE), ("madrasas, maktabs and mosques", GOLD), (".", WHITE)]], 76), cx, 480, 0.2),
        El(text_layer([[("Individual teachers", GOLD), (" can join too.", WHITE)]], 76), cx, 610, 0.9),
    ]))
    S.append((5.0, [
        El(text_layer([[("Try Ta’allam for 90 days.", WHITE)]], 96), cx, 470, 0.2),
        El(text_layer([[("We will show you what reaches home.", GOLD)]], 76), cx, 620, 1.0),
    ]))
    S.append((4.5, [
        El(logo_badge(250), cx, 400, 0.2, rise=0, dur=1.0),
        El(text_layer([[("Ta’allam", WHITE)]], 150, BOLD), cx, 690, 0.5),
    ]))
    return S


def main():
    out = os.path.join(HERE, "taallam-film.mp4")
    S = scenes()
    cmd = ["ffmpeg", "-y", "-loglevel", "error",
           "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
           "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=48000",
           "-shortest", "-c:v", "libx264", "-preset", "medium", "-crf", "16",
           "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "96k", "-movflags", "+faststart", out]
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    base = Image.new("RGBA", (W, H), BLACK + (255,))
    black = Image.new("RGB", (W, H), BLACK)
    FADE = 0.45
    total = 0.0
    for secs, els in S:
        n = round(secs * FPS)
        for i in range(n):
            t = i / FPS
            fr = base.copy()
            for e in els:
                e.draw(fr, t, secs)
            rgb = fr.convert("RGB")
            left = secs - t
            if left < FADE:
                rgb = Image.blend(black, rgb, ease(left / FADE))
            p.stdin.write(rgb.tobytes())
        total += secs
    p.stdin.close()
    p.wait()
    print(f"wrote {out}  ({total:.1f} s)")
    if "--sheet" in sys.argv:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", out, "-vf",
                        "fps=1/1.5,scale=480:-1,tile=6x7", "-frames:v", "1",
                        os.path.join(HERE, "check.jpg")])


if __name__ == "__main__":
    main()
