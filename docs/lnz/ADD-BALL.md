# [Add Ball]

Creates new ballz attached to ballz already defined in [[Ballz Info]](BALLZ-INFO.md) (or [[Add Ball]](ADD-BALL.md), but it is best practice to not chain add ballz on add ballz). Each row is one add ball positioned relative to its parent ball. Add ballz are numbered in row order, starting right after the last base ballz defined in [[Ballz Info]](BALLZ-INFO.md).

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
| 0 | base | base ball | Index of parent base ball, which can be a base ball defined in [Ballz Info](BALLZ-INFO.md) or another add ball listed earlier in this section |
| 1 | x | X offset | Sideways offset from the base ball where negative moves toward model's left and positive toward model's right |
| 2 | y | Y offset | Up and down offset from the base ball where negative moves up and positive moves down |
| 3 | z | Z offset | Front and back offset from the base ball where negative moves toward the front, positive toward the back |
| 4 | color | color | Ball fill color index from palette 0 to 255 |
| 5 | outline_color | outline color | Ball outline color index from palette 0 to 255 |
| 6 | speckle | speckle color | N/A |
| 7 | fuzz | fuzz | -1 = no fuzz, 0 = a little fuzz, 1+ more fuzz |
| 8 | group | group | Shared paint and inheritance behavior where -1 = no group |
| 9 | outline | outline | -2 = camera right outline, -1 = no outline, 0 = camera left outline, 1 = both sides outlined, 2+ = outlines of increasing thickness |
| 10 | size | ball size | Ball diameter |
| 11 | body_area | body area | How ball moves and how its connections behave in offspring where 0 = inherit parent base ball's body area |
| 12 | add_group | add group | When ball appears where 0 = always visible and 1 = only at special animation triggers |
| 13 | texture | texture | Ball texture index from [Texture List](TEXTURE-LIST.md) where -1 = no texture |
| 14 | anchor_ball | anchor ball (optional) | When missing or -1, ball uses ordinary sizing, but at 0 or above, ball size is calculated relative to that index ball |

## Ball numbers

Add ballz are numbered in row order, starting right after the base ballz: 67 for Catz and Dogz, 120 for Babyz. Stock files list ten **utility ballz** first, 67 to 76 for Catz and Dogz. These are alignment ballz the game uses for mounting, digging, and similar animations. Custom detail ballz usually start at 77.

## Notes

- Row order determines every ball number. Inserting or removing a row shifts all the numbers after it, so update every reference in [Linez](LINEZ.md), [Paint Ballz](PAINT-BALLZ.md), [Project Ball](PROJECT-BALL.md), [Omissions](OMISSIONS.md), and the override sections.
- Using `#N` variation blocks in [Add Ball] can cause row count shifts and break other references to the same ballz, if the number of ballz in variation blocks differ. To vary add ballz, it is best to list the hidden ball numbers per variation in [Omissions](OMISSIONS.md) and repeat and modify the same add ballz in variation blocks in order.
- Don't move add ballz with [Move](MOVE.md). Set their position in columns 1 to 3 here. Listing add ballz in [Move](MOVE.md) can crash the game.
- Leave the utility ballz, 67 to 76, alone unless you know what they do.

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base ballz that add ballz attach to, along with the ball number maps.
- [Linez](LINEZ.md): connects add ballz to the rest of the model.
- [Paint Ballz](PAINT-BALLZ.md): patches on ball surfaces.
- [Project Ball](PROJECT-BALL.md): anchors add ballz in place.
- [Omissions](OMISSIONS.md): hides add ballz and lets you vary them.
- [Texture List](TEXTURE-LIST.md): the textures column 13 points into.
- [Add Ball Override](ADD-BALL-OVERRIDE.md): moves add ballz in one variation.
