# [Whiskers]

Defines the whisker lines for Catz models. Each row connects a jowl ball to a whisker ball. Dogz models have no whiskers, and the section has no appreciable effect on them.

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
| 0 | jowl_ball | Start | The jowl ball where the line starts, 30 for the model's left jowl and 31 for the right in Catz |
| 1 | whisker_ball | End | The whisker ball where the line ends, 57 to 59 on the left and 60 to 62 on the right in Catz |
| 2 | color | Color (optional) | The color of the whisker line |

## Notes

- An empty [Whiskers] section removes the whiskers in the game.
- In LnzLive an empty [Whiskers] section falls back to the stock Catz connections instead.
- Listing only some whiskers makes the others disappear.
- Whisker length is changed with [Project Ball](PROJECT-BALL.md), not here.
- Whiskers ignore [Omissions](OMISSIONS.md) and tiny sizes.
- LnzLive ignores the optional color column.
- Numbers can be separated by spaces, commas, or tabs.

## Related sections

- [Project Ball](PROJECT-BALL.md): sets the whisker length.
- [Ballz Info](BALLZ-INFO.md): the jowl and whisker ball numbers.
- [Omissions](OMISSIONS.md): whiskers ignore omissions.