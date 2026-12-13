# Not.ch shader design guidelines

Not.ch uses a short gesture, a readable action label, and a Metal line effect to acknowledge a keyboard shortcut. Design the gesture first. The line effect should show the same motion at the scale of the whole notch.

## Plan the available space

Use **Compact** as the first design target. The simulated notch is 152 × 26 points in Compact, 190 × 32 in Classic, and 238 × 36 in Wide. These are SwiftUI logical points. The layout clips all effects to the rounded notch silhouette.

### Simulated notch

```text
                     Top edge of display
       ┌────────────────────────────────────────┐
       │                  ╭────╮                │
       │      symbol  ────╯ ◉  ╰────  label    │
       │                  ╰────╯                │
       ╰────────────────────────────────────────╯
                        camera lens
```

- Keep the glyph in the left wing and the label in the right wing. The current layout reserves a **46-point gap** between them and **14 points** of horizontal padding. Keep glyph motion inside the existing 18 × 17-point slot.
- Keep the **13-point simulated lens** stationary. The shader has zero alpha within an **8-point radius** of the center and feathers back to full strength over the next **1.8 points**. Measure that distance in points, before normalizing coordinates, so the mask remains circular on every style.
- Route strokes above and below the lens at about **10 points from its center**. Compact leaves about **3 points** between the centerline of each curve and the top or bottom edge at the lens. Use a narrow core and a soft edge there. Let the two lanes rejoin gradually farther out in the wings.
- Keep the simulated lens dark and visible. Its reflection is part of the static drawing. The animation should leave its appearance unchanged and avoid anything that resembles a camera activity light.

### Physical MacBook cutout

```text
                     Top edge of display
       ┌────────────────────────────────────────┐
       │          Physical camera cutout         │  hardwareInset
       ├────────────────────────────────────────┤
       │       symbol   effect field   label     │  effectsHeight
       ╰────────────────────────────────────────╯
```

The display’s top safe-area inset defines the area occupied by the camera housing. At rest only that upper area is present. While a shortcut plays, the notch extends below the cutout and the entire effect, glyph, and label render in that lower extension. The simulated camera mask is disabled there because the physical camera is outside the shader’s drawing area.

## Make the motion recognizable

| Action | Foreground gesture | Metal treatment |
| --- | --- | --- |
| Cut | Scissors close, then ease apart. | Two thin ember strokes split outward. Keep the spark accents brief and tied to the snip. |
| Copy | A second page separates from the original. | Two tapered blue lines travel in the same direction. The second is slightly delayed so it reads as an echo. |
| Paste | A page drops onto a clipboard. | Mint ripples propagate out from the landing. Keep the follow-through softer than the arrival. |
| Shift | The Shift symbol stays visible while either Shift key is held. | A thin teal sweep rises through each wing and dissolves before repeating. |
| Caps Lock | The Caps Lock symbol and Caps ON label stay visible while the lock is on. | A glint travels along an anchored indigo accent on each wing. |

Use a thin bright core with a softer halo that falls away quickly. Favor open lines with tapered ends so the black surface, camera, and label remain legible. Keep the glyph and label readable in grayscale. Color reinforces the action, and the movement and label identify it.

## Build an effect

1. **Set the cue and timing.** SwiftUI supplies progress from 0 to 1 over a **1.15-second** pulse. Let the recognizable gesture happen in the first half, then give the lines room to trail off. The common Metal envelope fades in over the first 8% of the pulse and begins its final fade at about 48%. For held or latched modifiers, use continuous periodic functions so the beginning and end of a loop match.
2. **Use the right coordinate system.** In `notchShortcut`, `position` and `size` are local to the effects rectangle and measured in points. Use their difference from the center for lens geometry. Use normalized `centered` for the animated field so the stroke spans each style. Negative `centered.y` is above the lens. Use the existing routed `centered.y` inside effect branches so the lines bend with the camera lanes.
3. **Shape the stroke.** Compute a signed distance to a curve, pass it through `filament` for a bright core and soft halo, and use a travel envelope like `travelingLine` to taper the ends. Tune locally in the action branch before adjusting shared routing or the fade envelope.
4. **Composite in order.** SwiftUI clips the Metal field to the silhouette and draws the glyph, label, and simulated lens over it. The shader multiplies the final alpha by `cameraMask` and returns premultiplied color. Apply that mask to the sum of all stroke, glow, and spark contributions so none leaks into the lens. A quiet background gives the lines room to read.
5. **Preserve the fallback.** With Reduce Motion, show the stationary glyph and label without the animated shader. On macOS 13, the SwiftUI gesture and label provide feedback without Metal. Keep enough meaning in these layers for the action to be understood on its own.

For a new shortcut, add the action and its shader selector in [`NotchController.swift`](../MacTool/Notch/NotchController.swift). Add the motion and static fallback in [`NotchGraphic.swift`](../MacTool/Notch/NotchGraphic.swift), then add the line treatment in [`NotchEffects.metal`](../MacTool/Notch/NotchEffects.metal). The [Settings demo](../MacTool/Notch/NotchSettingsView.swift) and the display overlay use the same graphic.

## Review the result

- Preview in **Settings → Not.ch → Notch Style**. Check all three sizes against a light and a dark desktop, starting with Compact.
- Inspect frames near **0.18**, **0.45**, and **0.72** of normalized progress. Look for a readable setup, a distinct action, and a clean fade. The upper and lower paths should both be visible while the foreground action stays out of the camera gap.
- When sampling an offscreen shader render, use pixel centers converted to points. Verify zero alpha throughout the simulated lens radius, then check samples along both curves. For the hardware layout, verify that the top cutout stays unchanged between idle and active frames and that effects appear beneath it.
- Try repeated shortcuts and a quick switch between actions. The next pulse should start cleanly with its own gesture and color. Verify that Reduce Motion keeps the layout and text legible.
- Run the signed app and check an attached display and a MacBook cutout when available. Verify that the overlay still passes clicks through to the menu bar.
