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
- Changing a ball's group number with the trait number can force offspring colors from the breed file or the mother; the working combination varies by base breed.
- A ball in group -1 can't be painted with the brush, a trick for stubborn ballz.
- The Scottie file includes a variant named rampbase. A programmers' comment in the file limits it to black ballz.
- LnzLive does not read this section.

## Related sections

- [[Ballz Info]](BALLZ-INFO.md)
- [[Add Ball]](ADD-BALL.md)
- [[Fur Markings]](FUR-MARKINGS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
