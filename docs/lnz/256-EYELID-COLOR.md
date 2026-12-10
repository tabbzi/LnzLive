# [256 Eyelid Color]

Sets the color of the eyelids drawn on the eye ballz. Stock files carry a single row with the color and a group number.

## Format

```text
[256 Eyelid Color]
color, group
```

Example:

```text
[256 Eyelid Color]
244 0
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | color | Color | The eyelid color, 0 to 255 |
| 1 | group | Group | Behaves very like a group number and helps with offspring color |

## Notes

- The second number is useful when offspring eyelids keep reverting to gray or black.
- Eyelids only show when the eye ballz are present. Omitting the eyes hides the lids as well.
- LnzLive reads the color from the first row only and ignores the group value.
- LnzLive falls back to color 244 when the section is missing.

## Related sections

- [Eyes](EYES.md): the eye and iris ballz the lids attach to.