# [Paint Ballz]

Places spots and patches on the surface of a base ball, such as markings and other details. Each row is one patch on one ball, positioned by a direction vector from the ball's center.

## Format

```text
[Paint Ballz]
base, diameter, direction_x, direction_y, direction_z, color, outline_color, fuzz, outline, group, texture[, anchor]
```

Example:

```text
[Paint Ballz]
9 62 0 0.957826 0.287348 39 -1 0 -1 -1 -1 1
10 62 0 0.957826 0.287348 39 -1 0 -1 -1 -1 1
11 62 0 0.957826 0.287348 39 -1 0 -1 -1 -1 1
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | base | Base ball | The ball the patch sits on |
| 1 | diameter | Diameter | The patch's size, as a percentage of the base ball's diameter |
| 2 | direction_x | Direction X | Patch position relative to the base ball's center. Values can be fractional |
| 3 | direction_y | Direction Y | Same as above |
| 4 | direction_z | Direction Z | Same as above. Never make all three zero, because that's the exact center of the ball and the game renders it as black blobs. At least one value must be non zero |
| 5 | color | Color | Patch fill color index from palette 0 to 255 |
| 6 | outline_color | Outline color | Patch outline color index from palette 0 to 255. Babyz files call this "outlineindex" |
| 7 | fuzz | Fuzz | -1 = no fuzz, 0 = a little fuzz, 1+ more fuzz |
| 8 | outline | Outline | Outline thickness where -1 = none |
| 9 | group | Group | Shared paint and inheritance behavior where -1 = no group. The patch never mutates in offspring |
| 10 | texture | Texture | Patch texture index where -1 = none. In Petz this number often refers to a base ball that already has the texture you want, rather than an index into [Texture List](TEXTURE-LIST.md) |
| 11 | anchor | Anchor (optional) | A scale hack column seen in some stock files. The value snaps to 0 or 1 and subtly shifts the patch's position |

## Notes

- Never use 0, 0, 0 for the direction. A patch at the exact center of a ball renders as black blobs. At least one of the three values must be non zero.
- If the texture column says N, the [Texture List](TEXTURE-LIST.md) needs at least N+1 rows, or the game may crash when the model breeds.
- Group -1 freezes the patch, so it won't change in offspring.
- There's no known limit on the number of paintballz, tested past 900. Paint clothing like shirts and pants doesn't count toward the ball limit.
- Patches ride on their base ball, which makes them a stable way to add markings.

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base ballz patches sit on, along with the ball number maps.
- [Texture List](TEXTURE-LIST.md): texture numbering and the color argument rules.
- [Add Ball](ADD-BALL.md): three dimensional ballz as an alternative to surface patches.