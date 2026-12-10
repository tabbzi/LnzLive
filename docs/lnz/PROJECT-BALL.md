# [Project Ball]

Holds one ball at a fixed distance from another ball. This is the classic way to anchor tails, legs, whiskers, and eyes. Each row names a stationary ball, a projected ball, and the distance between them.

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
| 1 | project_ball | Projected ball | The ball held at a distance from the stationary ball |
| 2 | amount | Distance | The distance between the two ballz, in raw LNZ units |

## Notes

- Projections can be used to space out tail ballz, where each tail ball anchors to the one before it, setting whisker length, and holding eyes in place.
- A distance of 0 presses the ballz together. To remove a body part entirely, use [Omissions](OMISSIONS.md).
- Row order matters in breeding as the game can reorder these rows when building a model file, and the same data in a different order can produce different shapes.
- To anchor add ball eyes, list the add ball first and the eye ball second, with a distance of 0.

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base ballz this section anchors, along with the ball number maps.
- [Move](MOVE.md): the softer way to hold ballz in place.
- [Omissions](OMISSIONS.md): removes parts instead of projecting them.
- [Eyes](EYES.md): anchors eyes.
- [Whiskers](WHISKERS.md): the whisker lines, whose length Project Ball sets.