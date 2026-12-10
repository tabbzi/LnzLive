# [Outline Color Override]

Gives listed ballz a replacement outline color in one variation. The most common use is changing iris outlines, which are the outline color most likely to survive into offspring.

## Format

```text
[Outline Color Override]
ball, outline_color
```

Example:

```text
[Outline Color Override]
#3
#2
#1
27, 2
28, 2
##
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball | Ball | The ball whose outline changes: a [Ballz Info](BALLZ-INFO.md) base ball or an [Add Ball](ADD-BALL.md) ball |
| 1 | outline_color | Outline color | Ball outline color index from palette 0 to 255 |

## Notes

- A variation that should keep the base outline colors needs an empty block with no rows before the next number or `##`. Without it, the override always wins for the listed ballz and the base outline colors never show through.
- The example above lets the base outlines show through. Variations 3 and 2 are empty, so ballz 27 and 28 keep their base outlines there. Variation 1 gives them outline color 2.
- Iris outlines are the exception to the rule that outline colors revert to black in offspring. They are also the outlines newcomers most often break.
- Link the variation across the override sections so outline color changes together with fill color, fuzz, and size. See [Variations](VARIATIONS.md).

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base outline colors this section replaces.
- [Color Info Override](COLOR-INFO-OVERRIDE.md), [Fuzz Override](FUZZ-OVERRIDE.md), [Ball Size Override](BALL-SIZE-OVERRIDE.md): the other override sections.
- [Variations](VARIATIONS.md): how the `#N` blocks work.
