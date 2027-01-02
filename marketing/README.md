# Instagram story tutorial

`crossyear-story.mp4` is a 35 s, 1080x1920, 60 fps walkthrough of the app.

Source: `story/story.html` (animation driven by `render(t)`) and `story/render.py`, which films it with Playwright and encodes one file per scene with ffmpeg.

Sound: `story/sound.py` synthesizes the soundtrack (pad, clicks, pops, whooshes, chimes) timed to the animation; `story/events.js` gives the exact times crosses appear.
