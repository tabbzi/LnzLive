# Variations

Variations are not a section of their own. Most sections can hold `#N` blocks that carry alternate rows for one model variation. The base rows always apply. When a variation is active, its rows apply after the base rows, so a ball listed in the variation takes the variation's values and a ball left out keeps its base values.

## Format

```text
[Section Name]
base rows
#2
variation 2 rows
#1
variation 1 rows
##
more base rows
```

Example:

```text
[Move]
;face
7,	0,	0,	-3
30,	-2,	0,	0
;ears
#2
9,	-14,	-5,	-20
11,	12,	15,	-30
#1
9,	-12,	15,	-30
11,	14,	-5,	-20
##
;body
2,	0,	8,	0
3,	0,	-6,	0
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | variation | `#N` | Starts variation N. Every row after it belongs to variation N, up to the next number or `##` |
| 1 | linked | `#N.L` | A letter after the number marks a linked variation |
| 2 | variation_name | `#N name` | Text after the number becomes the variation's display name in LnzLive. A leading dash is removed |
| 3 | group_end | `##` | Closes the current group and returns to base rows. Each `##` group becomes its own block in LnzLive's variation tree, and each block picks a variation on its own |

## Notes

- In LnzLive, the variation tree lists each block and lets you pick the active variation.
- An empty block, a number with no rows before the next number or `##`, registers the variation but changes nothing, so the base values show through.
- A letter after the variation number, like the A in `#3.A`, links it across sections so the override sections change together instead of each picking at random.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Omissions]](OMISSIONS.md)
- [[Color Info Override]](COLOR-INFO-OVERRIDE.md)
- [[Outline Color Override]](OUTLINE-COLOR-OVERRIDE.md)
- [[Fuzz Override]](FUZZ-OVERRIDE.md)
- [[Ball Size Override]](BALL-SIZE-OVERRIDE.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
