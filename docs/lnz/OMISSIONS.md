# [Omissions]

Hides ballz without removing them from the file. Each row is one ball number to leave out of the drawing. Hidden ballz keep their size and behavior.

## Format

```text
[Omissions]
ball_no
ball_no
```

Example:

```text
[Omissions]
4
5
17
28
29
41
65
66
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball_no | Ball | The number of a ball to hide, either a base ball from [Ballz Info](BALLZ-INFO.md) or an add ball from [Add Ball](ADD-BALL.md) |

## Notes

- Use this instead of shrinking a ball to -999. Hidden ballz keep their size and behavior, and offspring don't glitch.
- One ball number per line.
- Stock files commonly omit the utility ballz, 67 to 76 for Catz and Dogz. If you don't list them, they can pop into view at moments of excitement.
- Whiskers don't respond to [Omissions] or to tiny sizes. An empty [Whiskers] section is what removes them.
- To make a model eyeless, omit the eye ballz. Omitting only the iris does nothing. Eyelids, from [256 Eyelid Color], also disappear when the eye ballz are omitted.
- To vary add ballz between variations, list the unwanted ball numbers under `#N` blocks in [Omissions], not in [Add Ball](ADD-BALL.md). Putting `#N` blocks in [Add Ball](ADD-BALL.md) breaks the numbering.

## Related sections

- [Ballz Info](BALLZ-INFO.md): base ball numbers and the ball number maps.
- [Add Ball](ADD-BALL.md): add ball numbers. Omissions are how you vary them.
- [Eyes](EYES.md): omitting eyes and irises.
- [Whiskers](WHISKERS.md): the whisker lines, which ignore omissions.