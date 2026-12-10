# [Fuzz Override]

Gives listed ballz a replacement fuzz amount in one variation. Fuzz controls how fuzzy a ball's edge looks. This section works the same way as the other override sections and pairs with [Ball Size Override](BALL-SIZE-OVERRIDE.md) in the puppy trick.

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
| 0 | ball | Ball | The ball whose fuzz changes: a [Ballz Info](BALLZ-INFO.md) base ball or an [Add Ball](ADD-BALL.md) ball |
| 1 | fuzz | Fuzz | -1 = no fuzz, 0 = a little fuzz, 1+ more fuzz |

## Notes

- A variation that should keep the base fuzz amounts needs an empty block with no rows before the next number or `##`. Without it, the override always wins for the listed ballz and the [Ballz Info](BALLZ-INFO.md) fuzz never shows through.
- The example's `#2.B` is a linked variation and the empty `#1` block lets the base fuzz show through for variation 1. See [Variations](VARIATIONS.md).
- Copying the puppy file's [Fuzz Override] and [Ball Size Override](BALL-SIZE-OVERRIDE.md) rows into the adult file, with no `#N` numbers, makes the adult look like a pup its whole life. If the adult already has these sections, replace the data under them instead.

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base fuzz amounts this section replaces.
- [Ball Size Override](BALL-SIZE-OVERRIDE.md): the puppy trick pairs this section with [Ball Size Override].
- [Variations](VARIATIONS.md): how the `#N` blocks work.
