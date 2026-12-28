# [Palette]

Reads filename of a palette image to remap colors. Palettes are a modded feature unique to certain versions of PetzA.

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
| 0 | palette_name | Name | The palette name, matched to a palette file without file extension |

## Notes

- When the file is missing, LnzLive falls back to its default palette, or the Babyz palette in Babyz mode.
- PetzA matches the name exactly against the palette files in its resource/palettes folder and keeps the game's palette when the name is not found.
- This section can include [variations](VARIATIONS.md)!

## Related sections

- [Variations](VARIATIONS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!

Prism of Ratshack created the palette mod feature of PetzA, and more information on how to hex using palettes can be found here: https://ratshack.neocities.org/text/petz/paletteswapguide