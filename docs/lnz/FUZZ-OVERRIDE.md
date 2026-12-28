# [Fuzz Override]

Gives listed ballz a replacement fuzz amount in one variation. Pairs with [[Ball Size Override]](BALL-SIZE-OVERRIDE.md) in the puppy trick.

## Format

```text
[Fuzz Override]
ball, fuzz
```

Example:

```text
[Fuzz Override]
#2.B
38, 3
39, 3
12, 3
13, 3
4, 4
5, 4
#1
##
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball | Ball | The ball whose fuzz changes: a [[Ballz Info]](BALLZ-INFO.md) base ball or an [[Add Ball]](ADD-BALL.md) ball |
| 1 | fuzz | Fuzz | -1 = no fuzz, 0 = a little fuzz, 1+ more fuzz |

## Notes

- To keep the base fuzz in a variation, leave the block empty; see [[Variations]](VARIATIONS.md). Otherwise the override wins for every listed ball.
- The example's `#2.B` is a linked variation and the empty `#1` block lets the base fuzz show through for variation 1. See [[Variations]](VARIATIONS.md).
- Copying the puppy file's [Fuzz Override] and [[Ball Size Override]](BALL-SIZE-OVERRIDE.md) rows into the adult file, with no `#N` numbers, makes the adult look like a pup its whole life. If the adult already has these sections, replace the data under them instead.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Color Info Override]](COLOR-INFO-OVERRIDE.md)
- [[Outline Color Override]](OUTLINE-COLOR-OVERRIDE.md)
- [[Fuzz Override]](FUZZ-OVERRIDE.md)
- [[Ball Size Override]](BALL-SIZE-OVERRIDE.md)
- [Variations](VARIATIONS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
