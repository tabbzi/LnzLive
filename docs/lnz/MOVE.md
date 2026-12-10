# [Move]

Shifts base ballz away from their default positions. Each row moves one ball by an x, y, z offset. An optional fifth column ties the move to another ball, which helps hold the ball in place, a technique called anchoring.

## Format

```text
[Move]
ball_no, x, y, z[, relative_to]
```

Example:

```text
[Move]
18 0 0 10 18
52 0 -20 5 52
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball_no | Ball | The base ball to move, a number from [Ballz Info](BALLZ-INFO.md) |
| 1 | x | X offset | Sideways shift from the ball's default position. Negative = model's left, positive = model's right |
| 2 | y | Y offset | Up and down shift. Negative = up, positive = down |
| 3 | z | Z offset | Front and back shift. Negative = toward the front, positive = toward the back |
| 4 | relative_to | Relative ball (optional) | Another ball this move is relative to, which helps hold the moved ball in place. If left out, the ball moves relative to its own default position |

## Notes

- Offsets are relative to the ball's default position, in raw LNZ units, not pixels.
- The fifth column is an anchoring aid. It keeps a ball in a stable relationship to another ball, useful for angled legs, ears, and tails. It's not as rigid as [Project Ball](PROJECT-BALL.md).
- Listing the same ball twice with different relative ballz makes it move within the bounds set by those two ballz.
- Don't list add ballz here. Add ball positions are set in [Add Ball](ADD-BALL.md) columns 1 to 3. Listing add ballz in [Move](MOVE.md) can crash the game.

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base ballz this section moves, along with the ball number maps.
- [Project Ball](PROJECT-BALL.md): the firmer way to hold ballz in place.
- [Add Ball](ADD-BALL.md): positioning for add ballz.