# [Whiskers]

Defines the whisker lines for Catz models. Each row connects a jowl ball to a whisker ball.

## Format

```text
[Whiskers]
jowl_ball, whisker_ball, color
```

Example:

```text
[Whiskers]
30 57
30 58
30 59
31 60
31 61
31 62
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | jowl_ball | Start | The jowl ball where the line starts |
| 1 | whisker_ball | End | The whisker ball where the line ends |
| 2 | color | Color (optional) | The color of the whisker line |

## Notes

- LnzLive ignores the optional color column (haven't confirmed how it works in game yet).
- An empty [Whiskers] section removes the whiskers in the game.
- Listing only some whiskers makes the others disappear.
- Whiskers ignore [[Omissions]](OMISSIONS.md).

## Related sections

- [[Project Ball]](PROJECT-BALL.md)
- [[Ballz Info]](BALLZ-INFO.md)
- [[Omissions]](OMISSIONS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
