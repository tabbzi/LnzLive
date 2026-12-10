# [Add Ball Override]

Moves add ballz and can be used for [variations](VARIATIONS.md). Each row sets the x, y, z position of a single add ball.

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
| 0 | ball | ball | The add ball to move. Only add ballz from [Add Ball](ADD-BALL.md) can be listed |
| 1 | x | x | Ball x position using the same coordinates as columns 1 to 3 of [Add Ball](ADD-BALL.md) |
| 2 | y | y | Ball y position |
| 3 | z | z | Ball z position |

## Notes

- Only add ballz can be listed. A base ball number does nothing.
- Columns beyond z are ignored, so extra values on the row have no effect.
- The `#N` variation blocks work here the same way as in any other section. See [variations](VARIATIONS.md).

## Related sections

- [Add Ball](ADD-BALL.md): the add ballz this section moves, and the coordinates its columns mirror.
- [Variations](VARIATIONS.md): how the `#N` blocks work.
