# Cheesoid's Cheesy Pack 1 for Moho

Version 1.0.0 (in testing). Small, one-click Moho Pro tools by **Cheesoid** (Doug Craven using Anthropic Claude).

> ⚠️ **AI-written code.** Doug Craven designed and tests these tools; every line of code was written by Claude (AI), Anthropic. Please read AI-NOTICE.md, and back up your .moho files before using them on real work.

Most of these put a Moho command that's buried in a menu or a tool's settings onto a single Tools-panel button.

## Install only the ones you want

Each tool is its own zip, with its own short README and licence inside.

1. Pick the zips you want from the list below.
2. Unzip each one.
3. In Moho: **Scripts > Install Script... > Select A Script Folder**, and pick the `chz_...` folder inside (not the zip).
4. Restart Moho if a button doesn't appear in the Tools panel.

## The tools

| Tool | What it does | Shortcut for | Zip |
|---|---|---|---|
| **Hide & Reveal** 2.0 | One tool with picture buttons that hide selected (or reveal all) shapes, points and bones, plus shy bones on/off. Can also float as a small panel that stays put when you change tools. | Moho's Draw > Hide Selected Shape / Show All Shapes, Draw > Hide / Show points, Bone > Hide / Show, and Show/Hide Shy Bones. | `chz_hide_reveal_2.0.zip` |
| **Toggle Bone Strength** 1.1 | Sets the selected bones (or all bones, if none are selected) to strength 0. Click again to set them back. | Moho's Bone Strength tool: select bones, type 0. | `chz_toggle_bone_strength_1.1.zip` |
| **Make Bone Layer** 1.1 | Puts the selected layer(s) inside a new bone layer, at the same place in the stack, ready for Add Bone. | Moho's right-click > Group with Selection, then Convert to Bone. | `chz_make_bone_layer_1.1.zip` |
| **Grab Shape** 1.1 | Click any shape on the canvas: its layer becomes the current layer, with that shape selected, ready for the Style panel. | Moho's Alt+right-click (pick the layer), then a click with Select Shape. | `chz_grab_shape_1.1.zip` |
| **Centre Layer Origin** 1.2 | Moves a layer's origin (pivot) to the centre of its artwork, or of the selected points, without moving the artwork. | Moho's Set Origin tool, placed by eye. | `chz_centre_layer_origin_1.2.zip` |
| **Delete Keys at Playhead** 1.2 | Deletes every keyframe at the current frame on the selected layer(s): transform, bones, points, shapes, effects, switch. | Selecting each key at that frame on the timeline and deleting it. | `chz_delete_keys_at_playhead_1.2.zip` |
| **Delete All Animation** 1.3 | Deletes every keyframe after frame 0, in every layer and the camera. Actions are kept. | Moho's Animation > Delete Animation > All Animation > From Document. | `chz_delete_all_animation_1.3.zip` |
| **Add Simple Keyframe** 1.1 | One click keys Position, Scale and Rotation of the selected layer(s) at the current frame, holding their present values. | Keying each channel by hand on the timeline. | `chz_add_simple_keyframe_1.1.zip` |
| **Render Frame PNG** 3.7 | Renders one frame as a PNG (with transparency). Pick the frame with a slider, choose the folder and name, and a few render options. | Moho's File > Export Animation with Start and End set to one frame, format PNG. | `chz_render_frame_png_3.7.zip` |

## Put them all in one Tools-panel group

Moho puts newly installed tools wherever it likes. To gather the pack into its own group:

1. Open Moho's Preferences (**Edit > Preferences** on Windows) and go to **Tool Layout**.
2. Add a group named **Cheesy Pack**.
3. Move the pack's tools into it, then close Preferences.

## An easier way: Moho Power Launcher

Juggling lots of scripts? **[Moho Power Launcher](https://github.com/iamthecrave/Moho-Power-Launcher)**, also by Cheesoid, lets you tick the scripts you want before Moho starts, save sets of them, and arrange your Tools-panel groups with **Sort toolbar**, without editing Moho's files by hand. Free for noncommercial use.

## Good to know

- Made for **Moho Pro 14.5 on Windows**. Mac and other Moho versions are untested.
- Every tool's changes can be undone with Ctrl+Z, except where its README says otherwise.
- Nothing in your .moho files depends on these tools. Remove them and your work stays exactly as it is.
- Found a bug? Please open an issue and describe what you did and what happened.

## Licence

PolyForm Noncommercial 1.0.0: use, change or share these tools for any noncommercial purpose. Selling them, or using them in a paid product or service, is not allowed. See LICENSE.


---

## More from Cheesoid

- **[Moho Flipbook](https://github.com/iamthecrave/Moho-Flipbook)**: save almost any keyable trait to a pose with one click, and reuse it anywhere.
- **[Moho Power Launcher](https://github.com/iamthecrave/Moho-Power-Launcher)**: start Moho with only the scripts you want.
- **[Moho Point Studio](https://github.com/iamthecrave/Moho-Point-Studio-)**: split, add and reduce curve points from one tool.

All free for noncommercial use.
