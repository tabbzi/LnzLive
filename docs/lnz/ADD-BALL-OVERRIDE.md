# [Add Ball Override]

Moves add ballz, including per-[[variation]](VARIATIONS.md) ones. Each row sets the x, y, z position of a single add ball.

## Format

```text
[Add Ball Override]
ball, x, y, z
```

Example:

```text
[Add Ball Override]
95 75 99 20
96 88 88 20
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball | ball | The add ball to move. Only add ballz from [[Add Ball]](ADD-BALL.md) can be listed |
| 1 | x | x | Ball x position using the same coordinates as the x, y, z columns of [[Add Ball]](ADD-BALL.md) |
| 2 | y | y | Ball y position |
| 3 | z | z | Ball z position |

## Notes

- A base ball number does nothing.
- Columns beyond z are ignored.
- The `#N` variation blocks work here the same way as in any other section. See [[variations]](VARIATIONS.md).

## Related sections

- [[Add Ball]](ADD-BALL.md)
- [Variations](VARIATIONS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
