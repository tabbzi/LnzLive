# [Leg Extension]

Changes the length of the front and hind legs, in pixels. The first value is the front leg and the second is the hind leg.

## Format

```text
[Leg Extension]
front
hind
```

Example:

```text
[Leg Extension]
13
13
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | front | Front | Pixels added to the front legs |
| 1 | hind | Hind | Pixels added to the hind legs |

## Notes

- Use it to make the model hunch at the back, bring the front closer to the ground, or lift the whole model.
- The numbers have a practical limit before the model looks wrong.
- LnzLive applies a single value to both the front and hind legs.
- LnzLive ignores this section on Babyz models.

## Related sections

- [Body Extension](BODY-EXTENSION.md): the same idea for the body.