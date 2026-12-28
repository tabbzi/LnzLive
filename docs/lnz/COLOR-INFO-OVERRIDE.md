# [Color Info Override]

Gives listed ballz a replacement color in one variation; optional extra columns add group and texture. The main section for breed color variations.

## Format

```text
[Color Info Override]
ball, color[, group, texture]
```

Example:

```text
[Color Info Override]
;individual variation
;ears
#2
9,	45
90,	45
#1
9,	65
90,	65
##
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball | Ball | The ball to recolor: a [[Ballz Info]](BALLZ-INFO.md) base ball or an [[Add Ball]](ADD-BALL.md) ball |
| 1 | color | Color | Ball fill color index from palette 0 to 255 |
| 2 | group | Group (optional) | Shared paint and inheritance group; -1 = no group where ballz in the same group change color together when painted or bred; only applied when the row carries it |
| 3 | texture | Texture (optional) | Ball texture index from [[Texture List]](TEXTURE-LIST.md); only applied when the row carries it |

## Notes

- To keep the base colors in a variation, leave the block empty; see [[Variations]](VARIATIONS.md). Otherwise the override wins for every listed ball.
- Group and texture change only when the row carries them.
- Give the variation matching blocks in the other override sections so color changes with fuzz, size, and texture.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Texture List]](TEXTURE-LIST.md)
- [[Color Info Override]](COLOR-INFO-OVERRIDE.md)
- [[Outline Color Override]](OUTLINE-COLOR-OVERRIDE.md)
- [[Fuzz Override]](FUZZ-OVERRIDE.md)
- [[Ball Size Override]](BALL-SIZE-OVERRIDE.md)
- [Variations](VARIATIONS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
