# Ta’allam short film

- `taallam-film.mp4`: 60 s, 1920x1080, 30 fps, H.264. Silent (the audio track is empty).
- `make_video.py`: the source. Run `python3 make_video.py --sheet` to render again and write `check.jpg`.
- `assets/`: copies of the pictures used. The originals were not edited.
- `check.jpg`: one picture every 1.5 s, for a quick look.

## What is in it

| Item | Source | Licence |
|---|---|---|
| Logo | `Taallam pitch/html/img/logo.png` | The team's own |
| Teacher screens (register, marked Quran page, update) | `Demo screenshot kit/native/` | The team's own app; demo people only |
| Phone screens (pupil Quran homework, parent update) | `Taallam pitch/html/img/cut-*.png` | The team's own app; demo people only |
| Font: Avenir Next | macOS system font | Bundled with macOS (Apple / Monotype); not redistributed here, only used to draw the words |
| Pillow (Python) | drawing | MIT-CMU (HPND) |
| ffmpeg with libx264 | encoding | LGPL/GPL tools; no licence applies to the output |
| Music / voice | none | none |

The screenshots are only scaled to fit, with a slow 2 to 3 percent zoom. Nothing in them is cropped,
redrawn or covered. The script types no Arabic and no Quran text.

## Words on screen

All lines come from the brief or the pitch PDF. The small gold labels ("In the madrasa or maktab",
"The teacher’s update", "At home") and the four captions under the app screens are phrases from the
"Our solution" slide. The Sat to Fri row of dots is from the "Our why" slide.
