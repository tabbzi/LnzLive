# [Move]

Shifts base ballz away from their default positions. Each row moves one ball by an x, y, z offset. An optional fifth column ties the move to another ball, which helps anchor ballz movements to other ballz.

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
| 0 | ball_no | Ball | The base ball to move, a number from [[Ballz Info]](BALLZ-INFO.md) |
| 1 | x | X offset | Sideways shift from the ball's default position. Negative = model's left, positive = model's right |
| 2 | y | Y offset | Up and down shift. Negative = up, positive = down |
| 3 | z | Z offset | Front and back shift. Negative = toward the front, positive = toward the back |
| 4 | relative_to | Relative ball (optional) | Another ball this move is relative to. If left out, the ball moves relative to its own default position |

## Notes

- Offsets are relative to the ball's default position.
- Anchoring keeps a ball in a stable relationship to another ball, useful for angled legs, ears, and tails. Kind of similar to [[Project Ball]](PROJECT-BALL.md).
- Don't list add ballz here. Add ball positions are set in the x, y, z columns of [[Add Ball]](ADD-BALL.md) or [[Add Ball Override]](ADD-BALL-OVERRIDE.md).

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Project Ball]](PROJECT-BALL.md)
- [[Add Ball]](ADD-BALL.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
