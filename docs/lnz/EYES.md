# [Eyes]

Tells the game which ballz are the eyes and which are the irises. The first row lists the eye ballz and the second row the iris ballz, right then left. Any ballz can be listed, so custom add ball eyez work too.

## Format

```text
[Eyes]
right_eye, left_eye
right_iris, left_iris
```

Example:

```text
[Eyes]
32 8
38 14
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | right | Right | First row: the right eye ball. Second row: the right iris ball |
| 1 | left | Left | First row: the left eye ball. Second row: the left iris ball |

## Notes

- For the base game defaults, look up the eye and iris ball numbers in the [[Ballz Info]](BALLZ-INFO.md) maps.
- If you change any of the four, list all four, because the section works as a pair of rows.
- To make a model eyeless, omit the eye ballz with [[Omissions]](OMISSIONS.md). I don't think (but haven't tested) that empty section here works like [[Whiskers]](WHISKERS.md).
- Eyelids, from [[256 Eyelid Color]](256-EYELID-COLOR.md), only show when the eye ballz are present.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[256 Eyelid Color]](256-EYELID-COLOR.md)
- [[Whiskers]](WHISKERS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
