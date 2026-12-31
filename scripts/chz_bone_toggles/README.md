# Bone Toggles (AI)

Version 1.1. A Moho Pro Tools-panel button by Cheesoid (Doug Craven using Anthropic Claude).

> ⚠️ **AI-written code.** Doug Craven designed and tests it; every line of code was written by Claude (AI), Anthropic. Back up your .moho files before using it on real work.

## What it does

Opens a small floating panel with five bone buttons.

| Button | What it does |
|---|---|
| **LAYER** | Jumps to the rig's bone layer, and back to the layer you were on. |
| **STRENGTH** | Sets the selected bones (or all bones) to strength 0, or back to 1. |
| **MAKE SHY** | Marks the selected bones as shy, or unmarks them. |
| **SHOW SHY** | Hides all the rig's shy bones, or shows them. |
| **ISOLATE** | Hides every bone except the selected ones, or brings back the ones it hid. |

## Good to know

- The panel can sit anywhere, even outside Moho's window. Close it with its X.
- Shy and hidden bones still work and render as before.
- STRENGTH brings bones back at **1.0**, not at each bone's original strength. It only affects art bound by region or flexi binding.
- LAYER and ISOLATE forget when you close Moho. After that, ISOLATE brings back every hidden bone except shy ones.
- Needs Moho 14 or later.

## Install

1. Unzip this file.
2. In Moho: **Scripts > Install Script... > Select A Script Folder**, and pick the **chz_bone_toggles** folder (not the zip).
3. Restart Moho if the button doesn't appear in the Tools panel.

Made for Moho Pro 14.5 on Windows. Other versions and Mac are untested.

## Licence

PolyForm Noncommercial 1.0.0: use it, change it or share it for any noncommercial purpose. You may also use it to make animation you are paid for, including client and studio work. Selling it, or including it in a paid product or service, is not allowed. See LICENSE and ADDITIONAL-PERMISSION.md.


---

## More from Cheesoid

- **[Moho Flipbook](https://github.com/iamthecrave/Moho-Flipbook)**: save almost any keyable trait to a pose with one click, and reuse it anywhere.
- **[Moho Power Launcher](https://github.com/iamthecrave/Moho-Power-Launcher)**: start Moho with only the scripts you want.

All free for noncommercial use.
