# [Eyes]

Tells the game which ballz are the eyes and which are the irises. The first row lists the eye ballz and the second row the iris ballz, right side first, then left. Any ballz can be listed, so custom or add ball eyes work too.

## Format

```text
[Eyes]
right_eye, left_eye
right_iris, left_iris
```

Example:

```text
[Eyes]
32 8
38 14
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | right | Right | First row: the right eye ball. Second row: the right iris ball |
| 1 | left | Left | First row: the left eye ball. Second row: the left iris ball |

## Notes

- Stock defaults, right then left: Catz eyes 15 and 14, irises 28 and 27. Dogz eyes 32 and 8, irises 38 and 14.
- If you change any of the four, list all four, because the section works as a pair of rows.
- To make a model eyeless, omit the eye ballz with [Omissions](OMISSIONS.md). Shrinking them to -999 makes them reappear in offspring.
- Omitting only the iris does nothing. The eye ball has to be omitted too.
- Eyelids, from [256 Eyelid Color], only show when the eye ballz are present. Omitting the eyes hides the lids as well.
- You can point [Eyes] at add ballz. Omit the original eye ballz, otherwise the old eyes still show from their default spots.
- Eyes in oddly shaped breeds can drift. Holding them with [Project Ball](PROJECT-BALL.md) at distance 0, or pointing [Eyes] at stable ballz, keeps them put.

## Related sections

- [Ballz Info](BALLZ-INFO.md): the default eye and iris ballz, along with the ball number maps.
- [Omissions](OMISSIONS.md): removes eyes.
- [Project Ball](PROJECT-BALL.md): anchors eyes in place.
- [256 Eyelid Color](256-EYELID-COLOR.md): the eyelid color drawn on the eyes.
- [Whiskers](WHISKERS.md): the face lines that ignore omissions.