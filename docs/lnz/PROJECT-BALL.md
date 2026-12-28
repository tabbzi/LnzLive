# [Project Ball]

Moves a ball relative to another ball. Each row names a stationary ball, a project ball to move, and a percentage of the distance from the stationary ball to where it already exists.

## Format

```text
[Project Ball]
fixed_ball, project_ball, amount
```

Example:

```text
[Project Ball]
8 1 70
8 2 70
56 55 80
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | fixed_ball | Stationary ball | The ball that stays put |
| 1 | project_ball | Projected ball | The ball that gets moved relative to the stationary ball |
| 2 | amount | Percentage | The percentage of the distance to keep. 100 leaves the ball in place, 0 moves it towards the stationary ball, and higher values push it farther out |

## Notes

- Projections apply after other sections that move ballz like [[Move]](MOVE.md).

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Move]](MOVE.md)
- [[Omissions]](OMISSIONS.md)
- [[Eyes]](EYES.md)
- [[Whiskers]](WHISKERS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
