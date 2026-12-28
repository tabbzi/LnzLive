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
| 2 | fuzz | Fuzz | -1 = no fuzz, 0 = a little fuzz, 1+ more fuzz |
| 3 | color | Color | Line color index from palette 0 to 255, -1 = use the start ball's color |
| 4 | l_color | Left edge color | Line left edge color index from palette 0 to 255 |
| 5 | r_color | Right edge color | Line right edge color index from palette 0 to 255 |
| 6 | start_thickness | Start thickness | Thickness at the start ball end, as a percentage of the start ball |
| 7 | end_thickness | End thickness | Thickness at the end ball end, as a percentage of the end ball |
| 8 | full_outline | Outline (optional) | How the line's outline is drawn; base game files use 0 or -1 |
| 9 | draw_order | Draw order (optional) | Whether the line draws before or after the ballz: 0 tucks the ends inside the ballz, 1 shows squared ends at the ball edges |

## Notes

- In LnzLive, there is no limit to the number of linez that can render, but the Text Editor will warn about in game limits.
- Different thicknesses at the two ends make tapered lines.
- Linez rendering can jank out when the ballz are perfectly aligned. Sorry!

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Add Ball]](ADD-BALL.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
