# [Add Ball]

Adds new ballz on top of existing ones. Each row is one add ball positioned relative to its parent ball, which can be a base ball from [[Ballz Info]](BALLZ-INFO.md) or an add ball listed earlier in this section. Best practice is to not chain add ballz on add ballz, however, lest you lose track and suffer when manually duplicating add ballz...

## Format

```text
[Add Ball]
base, x, y, z, color, outline_color, speckle, fuzz, group, outline, size, body_area, add_group, texture[, anchor_ball]
```

Example:

```text
[Add Ball]
;base	x	y	z	color outline_color speckle fuzz group outline size body_area add_group texture
;tongue 79
63,	0,	0,	0,	1,	0,	0,	-1,	-1,	-1,	-1,	0,	0,	1,	63
;cheeks 80
56,	15,	5,	20,	105,	0,	0,	-1,	0,	-1,	40,	0,	0,	1 ; hey this is another comment
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | base | base ball | Index of the parent ball: a base ball from [[Ballz Info]](BALLZ-INFO.md) or an add ball listed earlier in this section |
| 1 | x | X offset | Sideways offset from the base ball. Negative = model's left, positive = model's right |
| 2 | y | Y offset | Up/down offset from the base ball. Negative = up, positive = down |
| 3 | z | Z offset | Front/back offset from the base ball. Negative = front, positive = back |
| 4 | color | color | Ball fill color index from palette 0 to 255 |
| 5 | outline_color | outline color | Ball outline color index from palette 0 to 255 |
| 6 | speckle | speckle color | Has no visible effect so leave it at -1 or 0 |
| 7 | fuzz | fuzz | -1 = no fuzz, 0 = a little fuzz, 1+ more fuzz |
| 8 | group | group | Shared paint and inheritance group; -1 = no group where ballz in the same group change color together when painted or bred |
| 9 | outline | outline | -2 = camera right outline, -1 = no outline, 0 = camera left outline, 1 = both sides outlined, 2+ = outlines of increasing thickness |
| 10 | size | ball size | Ball diameter |
| 11 | body_area | body area | Affects how the ball moves; 0 = inherit the parent base ball's body area |
| 12 | add_group | add group | When the ball appears; 0 = always visible, 1 = only at special animation triggers |
| 13 | texture | texture | Ball texture index from [[Texture List]](TEXTURE-LIST.md); -1 = no texture |
| 14 | anchor_ball | anchor ball (optional) | When missing or -1 the ball uses ordinary sizing; at 0 or above, its size is calculated relative to that index ball (like how size works for base ballz) |

## Ball numbers

Add ballz are numbered in row order, starting right after the base ballz. Base game files list utility ballz first, which serve as alignment ballz for mounting, digging, and similar animations.

## Notes

- Row order determines every ball number. Inserting or removing a row shifts all the numbers after it, so update every reference in [[Linez]](LINEZ.md), [[Paint Ballz]](PAINT-BALLZ.md), [[Project Ball]](PROJECT-BALL.md), [[Omissions]](OMISSIONS.md), and the override sections.
- Best practice is to not put `#N` variation blocks in [[Add Ball]](ADD-BALL.md): different row counts per variation shift every ball number after them. To vary add ballz, a better way is to hide the extras per variation in [[Omissions]](OMISSIONS.md) and repeat the same rows, in the same order, in each variation block.
- Don't move add ballz with [[Move]](MOVE.md). Set their relative xyz position instead in [Add Ball].
- Leave the utility ballz alone unless you know what they do.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Linez]](LINEZ.md)
- [[Paint Ballz]](PAINT-BALLZ.md)
- [[Project Ball]](PROJECT-BALL.md)
- [[Omissions]](OMISSIONS.md)
- [[Texture List]](TEXTURE-LIST.md)
- [[Add Ball Override]](ADD-BALL-OVERRIDE.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
