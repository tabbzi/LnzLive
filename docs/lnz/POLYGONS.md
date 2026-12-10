# [Polygons]

A Babyz section that fills a shape made of four ballz with color, texture, and edge colors. The programmers used it for the mouth, and it also works for wings and other flat areas.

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
| 8 | texture | Texture | A texture from [Texture List](TEXTURE-LIST.md) (optional) |

## Notes

- Only the first five fields are necessary.
- The four ball numbers define the shape, so add the ballz with [Add Ball](ADD-BALL.md) first when making a new area.
- The left and right edge colors are subtle and give a slightly shimmery look at the edges.
- In LnzLive a -1 in the color, left edge, or right edge field takes the first ball's color.
- The game keeps one extra column that never appears in the .lnz file: -1 shows the fill only, 0 or -2 shows the fill with all outline edges, 1 shows the fill with some edges, and 2 or above or -3 or below makes the polygon disappear.
- In the game this section does nothing outside Babyz.
- LnzLive draws polygons for every species.

## Related sections

- [Add Ball](ADD-BALL.md): creating the ballz the polygons use.
- [Texture List](TEXTURE-LIST.md): the texture the fill can use.
- [Linez](LINEZ.md): joining the polygon ballz with lines.