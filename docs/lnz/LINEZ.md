# [Linez]

Defines the lines that connect ballz into a shape. Each row joins two ballz. The line's thickness at each end is a percentage of that end's ball, so lines scale with the ballz they connect.

## Format

```text
[Linez]
start, end, fuzz, color, l_color, r_color, start_thickness, end_thickness[, full_outline, draw_order]
```

Example:

```text
[Linez]
56 52 0 -1 244 244 95 95 0 0
49 19 0 -1 -1 -1 100 100 -1 0
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | start | Start ball | The ball the line starts from |
| 1 | end | End ball | The ball the line joins to |
| 2 | fuzz | Fuzz | -1 = no fuzz, 0 = a little fuzz, 1+ more fuzz. It doesn't always pass to offspring |
| 3 | color | Color | Line color index from palette 0 to 255, -1 = use the start ball's color. This color passes to offspring |
| 4 | l_color | Left edge color | Line left edge color index from palette 0 to 255. It doesn't always pass to offspring |
| 5 | r_color | Right edge color | Line right edge color index from palette 0 to 255. It doesn't always pass to offspring |
| 6 | start_thickness | Start thickness | Thickness at the start ball end, as a percentage of the start ball |
| 7 | end_thickness | End thickness | Thickness at the end ball end, as a percentage of the end ball |
| 8 | full_outline | Outline (optional) | How the line's outline is drawn. Stock files use 0 or -1 |
| 9 | draw_order | Draw order (optional) | Whether the line draws before or after the ballz. 0 = the ends tuck inside the ballz, 1 = the squared ends show at the ball edges. It passes to offspring. In Babyz this column can also hold a ball number for a relative effect. In Petz, values above 1 behave as 1 and -1 as 0 |

## Notes

- Only the first three columns, start, end, and fuzz, are needed for a working line.
- [Default Linez Thickness] supplies the thickness when a row leaves out start_thickness and end_thickness.
- Different thicknesses at the two ends make tapered lines, useful for horns, whiskers, and skeleton looks.
- More than 324 lines in Petz, and the extras simply don't appear. There is no crash. Babyz loses lines the same way.
- A line to a ball that doesn't exist, usually a miscounted [Add Ball](ADD-BALL.md), produces the "laser line" effect. Remove or fix the reference.
- For connections to survive into offspring, the two ballz should share the same body area, see [Add Ball](ADD-BALL.md) column 11.
- Color -1 makes the line take the start ball's color, and that passes to offspring. The edge colors often don't.

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base ballz lines connect.
- [Add Ball](ADD-BALL.md): add ballz and their numbering.