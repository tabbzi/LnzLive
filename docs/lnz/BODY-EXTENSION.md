# [Body Extension]

Stretches the body along its length, in pixels. A positive value makes the body longer and a negative value makes it shorter.

## Format

```text
[Body Extension]
extension
```

Example:

```text
[Body Extension]
5
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | extension | Extension | Pixels to stretch the body, 0 for the stock length |

## Notes

- Large changes to body length are better made with add ballz and [Linez](LINEZ.md) lines than with this section.
- LnzLive ignores this section on Babyz models.

## Related sections

- [Face Extension](FACE-EXTENSION.md): the same idea for the face.
- [Leg Extension](LEG-EXTENSION.md): the same idea for the legs.