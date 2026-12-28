# [Polygons]

A Babyz section that fills a shape made of four ballz with color, texture, and edge colors.

## Format

```text
[Polygons]
ball1, ball2, ball3, ball4, color, l_edge_color, r_edge_color, fuzz, texture
```

Example:

```text
[Polygons]
; mouth
110,	111,	74,	73,	49,	-1	-1	0	-1
111,	112,	75,	74,	49,	-1	-1	0	-1
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball1 | First ball | The first corner of the polygon |
| 1 | ball2 | Second ball | The second corner |
| 2 | ball3 | Third ball | The third corner |
| 3 | ball4 | Fourth ball | The fourth corner |
| 4 | color | Color | The fill color |
| 5 | l_edge_color | Left edge | The color of the left edge of each line (optional) |
| 6 | r_edge_color | Right edge | The color of the right edge of each line (optional) |
| 7 | fuzz | Fuzz | The fuzz amount (optional) |
| 8 | texture | Texture | A texture from [[Texture List]](TEXTURE-LIST.md) (optional) |

## Notes

- LnzLive draws polygons for every species, but only works in game for Babyz.
- Only the first five fields are necessary.
- Using -1 in the color, left edge, or right edge field takes the first ball's color.
- The game keeps one extra column that never appears in the .lnz file: -1 shows the fill only, 0 or -2 shows the fill with all outline edges, 1 shows the fill with some edges, and 2 or above or -3 or below makes the polygon disappear.

## Related sections

- [[Add Ball]](ADD-BALL.md)
- [[Texture List]](TEXTURE-LIST.md)
- [[Linez]](LINEZ.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
