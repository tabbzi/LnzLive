# [Color Info Override]

Gives listed ballz a replacement color, and optionally a replacement group and texture, in one variation. Two columns set the color only. A third column adds the group. A fourth adds the texture. This is the main section for breed color variations.

## Format

```text
[Color Info Override]
ball, color[, group, texture]
```

Example:

```text
[Color Info Override]
;individual variation
;ears
#2
9,	45
90,	45
#1
9,	65
90,	65
##
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball | Ball | The ball to recolor: a [Ballz Info](BALLZ-INFO.md) base ball or an [Add Ball](ADD-BALL.md) ball |
| 1 | color | Color | Ball fill color index from palette 0 to 255 |
| 2 | group | Group (optional) | Shared paint and inheritance behavior where -1 = no group. Only applied when the row has a third column |
| 3 | texture | Texture (optional) | Ball texture index from [Texture List](TEXTURE-LIST.md). Only applied when the row has a fourth column |

## Notes

- A variation that should keep the base colors needs an empty block with no rows before the next number or `##`. Without it, the override always wins for the listed ballz and the [Ballz Info](BALLZ-INFO.md) colors never show through.
- Group and texture only change when the row carries them. A row with just a ball and a color leaves the group and texture alone.
- Link the variation across the override sections so color changes together with fuzz, size, and texture. See [Variations](VARIATIONS.md).

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base colors, groups, and textures this section replaces.
- [Texture List](TEXTURE-LIST.md): the textures the fourth column points into.
- [Outline Color Override](OUTLINE-COLOR-OVERRIDE.md), [Fuzz Override](FUZZ-OVERRIDE.md), [Ball Size Override](BALL-SIZE-OVERRIDE.md): the other override sections.
- [Variations](VARIATIONS.md): how the `#N` blocks work.
