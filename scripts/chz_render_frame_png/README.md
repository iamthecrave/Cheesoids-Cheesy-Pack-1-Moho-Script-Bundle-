# Render Frame PNG (AI)

Version 3.7. A Moho Pro Tools-panel button by Cheesoid (Doug Craven using Anthropic Claude).

> ⚠️ **AI-written code.** Doug Craven designed and tests it; every line of code was written by Claude (AI), Anthropic. Back up your .moho files before using it on real work.

## What it does

Renders one frame as a PNG (with transparency). A small window lets you pick the frame with a slider (the playhead follows), the folder and the name.

**Shortcut for:** Moho's File > Export Animation with Start and End set to one frame, format Image Sequence, PNG.

## Good to know

- Render options: antialiased edges, extra-smooth, half dimensions, shape and layer effects, do not premultiply.
- Autonumber (adds _1, _2 ...) or Overwrite; with both off it asks before replacing a file.
- With extra-smooth, half size and do-not-premultiply off it renders inside Moho without saving your file. Otherwise it saves your file and uses Moho's command-line renderer; a black window flashes briefly (Windows only).

## Install

1. Unzip this file.
2. In Moho: **Scripts > Install Script... > Select A Script Folder**, and pick the **chz_render_frame_png** folder (not the zip).
3. Restart Moho if the button doesn't appear in the Tools panel.

Made for Moho Pro 14.5 on Windows. Other versions and Mac are untested.

## Licence

PolyForm Noncommercial 1.0.0: use it, change it or share it for any noncommercial purpose. Selling it, or using it in a paid product or service, is not allowed. See LICENSE.


---

## More from Cheesoid

- **[Moho Flipbook](https://github.com/iamthecrave/Moho-Flipbook)**: save almost any keyable trait to a pose with one click, and reuse it anywhere.
- **[Moho Power Launcher](https://github.com/iamthecrave/Moho-Power-Launcher)**: start Moho with only the scripts you want.
- **[Moho Point Studio](https://github.com/iamthecrave/Moho-Point-Studio-)**: split, add and reduce curve points from one tool.

All free for noncommercial use.
