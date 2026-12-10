# [Palette]

Names a palette bitmap for the model. The original Petz games ignore this section. PetzA reads it in Petz 4 and draws the breed with the player's palette bitmap of that name. LnzLive reads it and applies the matching palette file.

## Format

```text
[Palette]
palette_name
```

Example:

```text
[Palette]
cottagecore
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | palette_name | Name | The palette name, matched to a palette file |

## Notes

- The name on the line directly below the header is the one used.
- LnzLive appends .png to the name and looks in the User Palettes folder first, then among the palettes bundled with the app.
- When the file is missing, LnzLive falls back to its default palette, or the Babyz palette in Babyz mode.
- PetzA matches the name exactly against the palette files in its resource/palettes folder and keeps the game's palette when the name is not found.

## Related sections

- [Texture List](TEXTURE-LIST.md): the textures drawn with the model's colors.