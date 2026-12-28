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

- LnzLive does not read this section, but planning to add functions that help in writing to it...
- Paint ballz use the num1:num2 form, where num1 is the base ball and num2 counts that ball's paint patches from 0.
- Plain numbers without a colon are straight up ball numbers.

## Related sections

- [[Paint Ballz]](PAINT-BALLZ.md)
- [[Fur Color Areas]](FUR-COLOR-AREAS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
