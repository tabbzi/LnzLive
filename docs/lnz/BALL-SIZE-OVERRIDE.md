# [Ball Size Override]

Replaces ball sizes, including per-[[variation]](VARIATIONS.md) ones. It writes the size column of [[Ballz Info]](BALLZ-INFO.md), relative to the ball's default.

## Format

```text
[Ball Size Override]
ball, size
```

Example:

```text
[Ball Size Override]
;individual variation
;eyes
#3
14,	-6
15,	10
#2
14,	-6
15,	10
#1
14,	6
15,	-3
##
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball | Ball | The ball to resize: a [[Ballz Info]](BALLZ-INFO.md) base ball or an [[Add Ball]](ADD-BALL.md) ball |
| 1 | size | Size | Ball size relative to its default for this breed: 0 = the normal size, negative = smaller, positive = larger |

## Notes

- The size is an offset from default size for that ball, not an absolute size.
- To keep the base size in a variation, leave the block empty; see [[Variations]](VARIATIONS.md). Otherwise the override wins for every listed ball.
- Give the variation matching blocks in the other override sections so size changes with color, fuzz, and texture.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Add Ball]](ADD-BALL.md)
- [[Fuzz Override]](FUZZ-OVERRIDE.md)
- [Variations](VARIATIONS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
