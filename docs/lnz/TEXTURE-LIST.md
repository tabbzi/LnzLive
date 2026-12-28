# [Texture List]

Names the texture images that ballz, paintballz, linez, and polygonz render. Each row is one texture. Ballz refer to it by row number, where 0 is the first row, 1 the second, and so on.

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
| 0 | filepath | Path | Where the game looks for the image. `\art\textures\` is inside the game's files, `\resource\...` is the game's resource folders, and `\ptzfiles\dog\xx\` is inside a breed file, where xx is the breed code |
| 1 | transparent_color | Color argument | How the texture mixes with the ball's color. 1 = the texture is tinted to the ball's color. 0 = the texture shows its own colors, and the ball's color only comes through in the opaque range. 10 to 149 = the ball's color shows through wherever the texture uses that color |
| 2 | width | Width (optional) | Intended width over which the texture should tile |
| 3 | height | Height (optional) | Intended height over which the texture should tile |

## Notes

- Row order is the texture number. The texture column in [[Ballz Info]](BALLZ-INFO.md), [[Add Ball]](ADD-BALL.md), and [[Paint Ballz]](PAINT-BALLZ.md) counts rows from 0.
- In game, textures do not render if the ball's color is outside of the game's texturable range, 10 to 149 in Petz and 10 to 230 in Babyz.
- A color argument like 60 allows the ball's color show through wherever the texture's pixels are also color 60.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Add Ball]](ADD-BALL.md)
- [[Paint Ballz]](PAINT-BALLZ.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
