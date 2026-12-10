# [Fur Markings]

Groups ballz and paint ballz into markings so offspring inherit the right patterns. Each row starts with a group type and lists the ballz or paint ballz that form one marking.

## Format

```text
[Fur Markings]
group_type, marking_ballz
```

Example:

```text
[Fur Markings]
3			16:0 17:0 18:0 22:0 19:0 20:0 21:0 23:0 49:0 50:0 51:0 34:0 52:0 53:0 54:0 35:0
0			24:0 24:1 24:2 24:3 24:4 24:5
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | group_type | Group type | 0 Normal, 1 BodyArea, 2 Primary, or 3 Paw |
| 1 | marking_ballz | Marking ballz | The ballz or paint ballz forming one marking, separated by spaces |

## Notes

- Paint ballz use the num1:num2 form, where num1 is the base ball and num2 counts that ball's paint patches from 0.
- Plain numbers without a colon are ball numbers from [Ballz Info](BALLZ-INFO.md) or [Add Ball](ADD-BALL.md).
- Group type 3 lists the paw pads, and every stock breed with this section carries a paw row.
- Whatever a breed file lists here replaces the master file's [Fur Markings], so leaving out the paw row lets the paw pads mutate illogically.
- Group type 1, BodyArea, replaces the entire area and is used especially with dog ears.
- The Dalmatian lists only some of its paint ballz here, which is part of why spots that are not black are hard to breed.
- LnzLive does not read this section.

## Related sections

- [Paint Ballz](PAINT-BALLZ.md): the paint patches listed in num1:num2 form.
- [Fur Color Areas](FUR-COLOR-AREAS.md): the sibling section for fur colors.