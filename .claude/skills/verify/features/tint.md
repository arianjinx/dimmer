# Shade color

## Sub-features

- Black, Warm, Amber or Red, from Settings › Shade color.
- The color never changes the alpha, so the 10% floor holds in every color.

## How to get to it (user POV)

Menu › Settings… › Shade color.

## Driving it with scripts/drive

`tint-keeps-alpha` launches with `-tint red -brightness 0.4` and expects alpha 0.6 on every screen.

## Gotchas

- The window list has no color, and `screencapture` needs Screen Recording permission. A person checks the color.
