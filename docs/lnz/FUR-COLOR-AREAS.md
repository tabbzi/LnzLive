# [Fur Color Areas]

Groups ballz into fur color areas and helps control whether offspring take their colors from the breed file or from the mother.

## Format

```text
[Fur Color Areas]
fur_color_trait, ball_with_base_color, color_areas
```

Example:

```text
[Fur Color Areas]
1 2 0 1 3 5
2 22 4
5 7 2
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | fur_color_trait | Trait | The fur color trait number |
| 1 | ball_with_base_color | Base ball | The ball that carries the base color for the group |
| 2 | color_areas | Color areas | The color areas in the group, separated by commas or spaces |

## Notes

- Some breeds list color areas 0 to 7 and others, such as the Russian Blue and the Calico, list only 0 to 3.
- Changing a ball's group number together with the trait number can force offspring colors to come from the breed file or from the mother, and the working combination varies by base breed.
- Balls with a group number of -1 cannot be painted with the paint brush, which can be used for stubborn ballz.
- The Scottie file includes a rampbase variant that the programmers' comment limits to black ballz.
- LnzLive does not read this section.

## Related sections

- [Ballz Info](BALLZ-INFO.md): the group numbers of the base ballz.
- [Add Ball](ADD-BALL.md): the group numbers of the add ballz.
- [Fur Markings](FUR-MARKINGS.md): the sibling section for markings.