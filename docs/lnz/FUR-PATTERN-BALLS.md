# [Fur Pattern Balls]

Lists the cosmetic add ballz that form fur patterns, so their colors stay true in offspring.

## Format

```text
[Fur Pattern Balls]
addballs: ball_numbers
```

Example:

```text
[Fur Pattern Balls]
addballs: 92 93 94 95
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | addballs | Addballs | The add ball numbers that form the pattern, listed after addballs: |

## Notes

- Use this for cosmetic add ballz, such as tabby tail and leg stripes or a Maine Coon ruff, that join each other but not structural ballz.
- Listed pattern ballz keep their color in offspring, so tabby stripes stay black while the rest of the model mutates.
- List each body area on its own line.
- Structural add ballz, such as the Great Dane's extra tail ballz, are not listed and mutate with the rest of the body.
- LnzLive does not read this section.

## Related sections

- [Add Ball](ADD-BALL.md): the add ballz this section references.
- [Fur Color Areas](FUR-COLOR-AREAS.md): the sibling section for fur colors.