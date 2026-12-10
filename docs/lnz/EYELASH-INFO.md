# [Eyelash Info]

A Babyz section that draws eyelashes on the eye ballz. It lists the lash lengths, the side lash angle and spacing, the lash color, and the eyebrow ballz the lashes draw in front of.

## Format

```text
[Eyelash Info]
lengths, -1
angle
spacing
color
left eyebrow ballz, -1
right eyebrow ballz, -1
```

Example:

```text
[Eyelash Info]
4, 5, 6, 5, 4, -1
15
50
244
37, 39, 41, 43, 45, -1
38, 40, 42, 44, 46, -1
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | lengths | Lengths | The eyelash lengths, any count, must end with -1 |
| 1 | angle | Angle | The angle of the side lashes, 0 to 64 |
| 2 | spacing | Spacing | The spacing between lashes, 0 to 100 |
| 3 | color | Color | The color shared by all lashes |
| 4 | left_eyebrow | Left eyebrow | The left eyebrow ballz, which must end with -1 |
| 5 | right_eyebrow | Right eyebrow | The right eyebrow ballz, which must end with -1 |

## Notes

- The game knows the lengths line has ended when it reaches -1.
- Lashes that sit too close together merge.
- The eyebrow lines tell the game to draw the lashes in front of the eyebrow ballz.
- If each eyebrow line holds only -1, the eyelashes disappear entirely.
- Removing the two eyebrow lines entirely crashes the game. Leave them alone.
- Boy and girl Babyz look the same apart from eyelashes, so lashes can be added to the boy file or removed from the girl file.
- LnzLive reads only the first four lines and ignores the eyebrow lines.
- An eyelash color of -1 falls back to the eyelid color from [256 Eyelid Color](256-EYELID-COLOR.md) in LnzLive.

## Related sections

- [256 Eyelid Color](256-EYELID-COLOR.md): the eyelid color the lashes fall back to.
- [Eyes](EYES.md): the eye ballz the lashes attach to.