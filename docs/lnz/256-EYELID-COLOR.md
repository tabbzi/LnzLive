# [256 Eyelid Color]

Sets color index and inheritance group of eyelids. Minorly annoyed that the developers didn't just call it "Eyelid Color".

## Format

```text
[256 Eyelid Color]
color, group
```

Example:

```text
[256 Eyelid Color]
244 0
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | color | Color | Eyelid color index |
| 1 | group | Group | Group number for offspring color inheritance |

## Notes

- LnzLive reads the color from the first row only and ignores the group value.
- LnzLive falls back to color 244 when the section is missing.
- Babyz do not set eyelid color in LNZ. Please use Lnz Pro, Deux Hex, or another tool to modify their eyelid colors.

## Related sections

- [[Eyes]](EYES.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
