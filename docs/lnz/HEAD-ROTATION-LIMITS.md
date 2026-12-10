# [Head Rotation Limits]

Sets the range the head can rotate, in degrees, as a minimum and a maximum.

## Format

```text
[Head Rotation Limits]
min, max
```

Example:

```text
[Head Rotation Limits]
-75 75
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | min | Minimum | The smallest allowed rotation, in degrees |
| 1 | max | Maximum | The largest allowed rotation, in degrees |

## Notes

- Usually found in the master file.
- Can be added to a breed file like any other section.
- LnzLive does not read this section.

## Related sections

- [Head Tilt Limits](HEAD-TILT-LIMITS.md): the matching tilt section.
- [Head Shot](HEAD-SHOT.md): the head pose used in the model's picture.