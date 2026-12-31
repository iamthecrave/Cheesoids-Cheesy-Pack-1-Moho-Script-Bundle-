# Add Simple Keyframe (AI)

Version 1.2. A Moho Pro Tools-panel button by Cheesoid (Doug Craven using Anthropic Claude).

> ⚠️ **AI-written code.** Doug Craven designed and tests it; every line of code was written by Claude (AI), Anthropic. Back up your .moho files before using it on real work.

## What it does

Adds keys at the current frame for the selected layers: position, scale and rotation, plus the points of vector layers and the bones of bone layers.

## Good to know

- On the current layer it keys the selected points or bones, or all of them if none are selected. Other selected layers get all of theirs.
- Nothing moves on that frame, but a key in the middle of a move can change the easing around it.
- Motion from smart bones or bone dynamics isn't baked in.
- Layers shifted in time are keyed at their own frame.
- One Undo for everything.

## Install

1. Unzip this file.
2. In Moho: **Scripts > Install Script... > Select A Script Folder**, and pick the **chz_add_simple_keyframe** folder (not the zip).
3. Restart Moho if the button doesn't appear in the Tools panel.

Made for Moho Pro 14.5 on Windows. Other versions and Mac are untested.

## Licence

PolyForm Noncommercial 1.0.0: use it, change it or share it for any noncommercial purpose. You may also use it to make animation you are paid for, including client and studio work. Selling it, or including it in a paid product or service, is not allowed. See LICENSE and ADDITIONAL-PERMISSION.md.


---

## More from Cheesoid

- **[Moho Flipbook](https://github.com/iamthecrave/Moho-Flipbook)**: save almost any keyable trait to a pose with one click, and reuse it anywhere.
- **[Moho Power Launcher](https://github.com/iamthecrave/Moho-Power-Launcher)**: start Moho with only the scripts you want.

All free for noncommercial use.
