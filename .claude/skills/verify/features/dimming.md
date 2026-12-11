# Dimming the screens

## Sub-features

- A black window over every screen, at alpha 1 minus brightness.
- Brightness never below 10%, so the alpha never passes 0.9.
- No window at all at full brightness or with the shade off.

## How to get to it (user POV)

Open the sun icon's menu and drag the slider, scroll over the icon, or press ⌃⌥⌘↑ and ⌃⌥⌘↓. Dim Screens turns the shade off and on.

## Driving it with scripts/drive

`-brightness` and `-enabled` set the same keys the slider and the toggle write. `half` expects one layer-1001 window per screen at alpha 0.5 with the screen's bounds. `floor-holds` asks for 1% and expects 0.9. `full-brightness-no-overlay` and `shade-off-no-overlay` expect no layer-1001 window on two looks.

## Gotchas

- A sleeping display reports a window 90% the screen's size. Wake it first.
- The slider and scroll are not driven; only their saved value is.
