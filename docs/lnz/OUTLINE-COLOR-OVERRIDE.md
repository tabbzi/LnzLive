# [Outline Color Override]

Gives listed ballz a replacement outline color in one variation. The most common use is changing iris outlines, which are the outline color most likely to survive into offspring.

## Format

```text
[Outline Color Override]
ball, outline_color
```

Example:

```text
[Outline Color Override]
#3
#2
#1
27, 2
28, 2
##
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball | Ball | The ball whose outline changes: a [[Ballz Info]](BALLZ-INFO.md) base ball or an [[Add Ball]](ADD-BALL.md) ball |
| 1 | outline_color | Outline color | Ball outline color index from palette 0 to 255 |

## Notes

- To keep the base colors in a variation, leave the block empty; see [[Variations]](VARIATIONS.md). Otherwise the override wins for every listed ball.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Color Info Override]](COLOR-INFO-OVERRIDE.md)
- [[Outline Color Override]](OUTLINE-COLOR-OVERRIDE.md)
- [[Fuzz Override]](FUZZ-OVERRIDE.md)
- [[Ball Size Override]](BALL-SIZE-OVERRIDE.md)
- [Variations](VARIATIONS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
