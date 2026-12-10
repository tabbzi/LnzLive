# [Texture List]

Names the textures, the fur file bitmaps, that ballz and patches can wear. Each row is one texture. Ballz refer to it by row number, where 0 is the first row, 1 the second, and so on.

## Format

```text
[Texture List]
filepath, transparent_color[, width, height]
```

Example:

```text
[Texture List]
\art\textures\hair20.bmp 1 256 256
\art\textures\hair11.bmp 1 256 256
\art\textures\hair6.bmp 1 256 256
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | filepath | Path | Where the game looks for the bitmap. `\art\textures\` is inside the game's files, `\resource\...` is the game's resource folders, and `\ptzfiles\dog\xx\` is inside a breed file, where xx is the breed code |
| 1 | transparent_color | Color argument | How the texture mixes with the ball's color. 1 = the texture is tinted to the ball's color. 0 = the texture shows its own colors, and the ball's color only comes through in the opaque range. 10 to 149 = the ball's color shows through wherever the texture uses that color |
| 2 | width | Width (optional) | Usually 256. LnzLive reads this and the next value as the texture's width and height |
| 3 | height | Height (optional) | Usually 256 |

## Notes

- Row order is the texture number. The texture column in [Ballz Info](BALLZ-INFO.md), [Add Ball](ADD-BALL.md), and [Paint Ballz](PAINT-BALLZ.md) counts rows from 0.
- To see a texture on a ball, the ball's color must be in the blend range, 10 to 149. Opaque colors, 0 to 9 and 150 to 255, block it.
- A color argument like 60 lets the ball's color show through wherever the texture's background is color 60, handy for tinted patterns such as pink stripes on an orange tabby.
- The two extra numbers, usually 256 256, adjust blending in the game. The third adjusts how strongly the texture's markings show or mix with the ball's color, and the fourth can change how part of the ball looks. Small values can make lines unstable.
- Petz 5 always prefers an original game fur file over a custom file with the same name, so give custom textures unique names.
- Custom textures must be BMP files with 256 colors. Petz 5 wants sizes in multiples of 32 pixels, up to 128 by 128. Rectangular sizes work too, such as 64 by 32.
- A matching folder on the hard drive takes priority over the game's internal files. You can put textures in an `\art\textures\` folder next to the game and the game will find those first.

## Related sections

- [Ballz Info](BALLZ-INFO.md): column 7 points into this list.
- [Add Ball](ADD-BALL.md): column 13 points into this list.
- [Paint Ballz](PAINT-BALLZ.md): column 10 points into this list, with the base ball quirk.