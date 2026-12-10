# [Ball Size Override]

Replaces ball sizes and can be used for [variations](VARIATIONS.md). It writes the same size value that column 5 of [Ballz Info](BALLZ-INFO.md) fills, so it changes how large a ball is relative to its default ball size.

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
| 0 | ball | Ball | The ball to resize: a [Ballz Info](BALLZ-INFO.md) base ball or an [Add Ball](ADD-BALL.md) ball |
| 1 | size | Size | Ball size relative to its default for this breed: 0 = the normal size, negative = smaller, positive = larger |

## Notes

- The size is an offset from default size for that ball, not an absolute size.
- A variation that should keep the base size needs an empty block with no rows before the next number or `##`. Without it, the override always wins for the listed ballz and the base sizes never show through.
- Link the variation across the override sections so size changes together with color, fuzz, and texture. See [Variations](VARIATIONS.md).

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base sizes this section replaces.
- [Add Ball](ADD-BALL.md): add ballz can be listed here too.
- [Fuzz Override](FUZZ-OVERRIDE.md): the puppy trick pairs this section with [Fuzz Override].
- [Variations](VARIATIONS.md): how the `#N` blocks work.
