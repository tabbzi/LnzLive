# [Paint Ballz]

Places spots on the surface of a base ball. Each row is one paintball on one ball, placed by an x, y, z direction from the ball's center.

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
| 0 | base | Base ball | The ball the paintball sits on |
| 1 | diameter | Diameter | The paintball's size, as a percentage of the base ball's diameter |
| 2 | direction_x | Direction X | Paintball position relative to the base ball's center. Values can be decimals |
| 3 | direction_y | Direction Y | Same as above |
| 4 | direction_z | Direction Z | Same as above |
| 5 | color | Color | Paintball fill color index from palette 0 to 255 |
| 6 | outline_color | Outline color | Paintball outline color index from palette 0 to 255. Babyz files call this "outlineindex" |
| 7 | fuzz | Fuzz | -1 = no fuzz, 0 = a little fuzz, 1+ more fuzz |
| 8 | outline | Outline | Outline thickness; -1 = none |
| 9 | group | Group | Shared paint and inheritance group; -1 = none. The paintball never mutates in offspring |
| 10 | texture | Texture | Paintball texture index; -1 = none |
| 11 | anchor | Anchor (optional) | Whether paintball gets smaller when base ball rotates out of view (unanchored); 0 for anchored and 1 for unanchored |

## Notes

- Using 0, 0, 0 for the direction puts the paintball at the exact center of a ball. At least one of the three values must be non zero for paintball to render on the surface of its base ball.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Texture List]](TEXTURE-LIST.md)
- [[Add Ball]](ADD-BALL.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
