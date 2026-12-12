# SketchCam

A lightweight screen recorder built in **Processing (Java mode)** using `java.awt.Robot` for screen capture, a background queue thread for fast frame saving, and **FFmpeg** for `.mp4` video export.

## Features

- **Screen Capture:** Captures the primary screen into Processing `PImage` frames using `java.awt.Robot`.
- **Live Preview & Status:** Displays a scaled live preview inside the SketchCam window along with a recording indicator, captured frame count, and background save queue size.
- **Non-Blocking Disk Writes:** Saves `.tga` frames on a separate background thread via `savePath()` so disk writes do not stall the main capture loop.
- **Custom Export Folder & Timestamps:** Prompts you to choose an export directory before encoding, saving videos as `SketchCam_YYYY-MM-DD_HH-MM-SS.mp4`.

## Requirements

- **Processing** (Java mode)
- **FFmpeg** — either added to your System `PATH` or placed at `data/ffmpeg.exe` inside your sketch folder

## Controls

| Key | Action |
| --- | --- |
| `SPACE` | Start / stop recording frames |
| `E` | Open folder chooser and export captured frames to `.mp4` |

## Setup

1. Open the SketchCam `.pde` sketch in **Processing**.
2. *(Optional)* Add `ffmpeg.exe` to your System `PATH` or copy it into a `data/` folder inside your sketch directory.
3. *(Optional)* Add a square PNG (such as `64x64` or `128x128`) as `data/icon.png` if setting a custom window icon via `surface.setIcon(...)`.
4. Run the sketch, press `SPACE` to record, stop recording, and press `E` to pick an export folder and render the `.mp4`.

## Recommended `.gitignore`

Keep temporary `.tga` frame dumps and large exported videos out of Git:

```gitignore
frames/
*.tga
*.mp4
