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
| 0 | ball_no | Ball | The number of a ball to hide, either a base ball from [[Ballz Info]](BALLZ-INFO.md) or an add ball from [[Add Ball]](ADD-BALL.md) |

## Notes

- Using omissions instead of shrinking a ball to -999 is a best practice.
- One ball number per line.
- Base game files commonly omit the utility ballz.
- Whiskers don't respond to [Omissions] or to tiny sizes. An empty [Whiskers] section is what removes those.
- To vary add ballz between variations, you can list the unwanted ball numbers under `#N` blocks in [Omissions], not in [[Add Ball]](ADD-BALL.md). Putting `#N` blocks in [[Add Ball]](ADD-BALL.md) can break the ball numbering, if variation blocks contain different number of entries.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Add Ball]](ADD-BALL.md)
- [[Eyes]](EYES.md)
- [[Whiskers]](WHISKERS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
