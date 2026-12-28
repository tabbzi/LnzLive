# [Eyelash Info]

A Babyz section that draws eyelashes on the eye ballz. It lists the lash lengths, the side lash angle and spacing, the lash color, and the eyebrow ballz the lashes draw in front of.

## Format

```text
[Eyelash Info]
lengths, -1
angle
spacing
color
left eyebrow ballz, -1
right eyebrow ballz, -1
```

Example:

```text
[Eyelash Info]
4, 5, 6, 5, 4, -1
15
50
244
37, 39, 41, 43, 45, -1
38, 40, 42, 44, 46, -1
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | lengths | Lengths | The eyelash lengths, any count, must end with -1 |
| 1 | angle | Angle | The angle of the side lashes, 0 to 64 |
| 2 | spacing | Spacing | The spacing between lashes, 0 to 100 |
| 3 | color | Color | The color shared by all lashes |
| 4 | left_eyebrow | Left eyebrow | The left eyebrow ballz, which must end with -1 |
| 5 | right_eyebrow | Right eyebrow | The right eyebrow ballz, which must end with -1 |

## Notes

- LnzLive reads only the first four lines and ignores the eyebrow lines.
- Lnzlive falls back to using the eyelid color from [[256 Eyelid Color]](256-EYELID-COLOR.md) when eyelash color is -1.
- If each eyebrow line holds only -1, the eyelashes disappear entirely.

## Related sections

- [[256 Eyelid Color]](256-EYELID-COLOR.md)
- [[Eyes]](EYES.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
