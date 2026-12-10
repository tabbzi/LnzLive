# [Head Tilt Limits]

Sets the range the head can tilt, in degrees, as a minimum and a maximum.

## Format

```text
[Head Tilt Limits]
min, max
```

Example:

```text
[Head Tilt Limits]
-50 50
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | min | Minimum | The smallest allowed tilt, in degrees |
| 1 | max | Maximum | The largest allowed tilt, in degrees |

## Notes

- Usually found in the master file.
- Can be added to a breed file like any other section.
- LnzLive does not read this section.

## Related sections

- [Head Rotation Limits](HEAD-ROTATION-LIMITS.md): the matching rotation section.
- [Head Shot](HEAD-SHOT.md): the head pose used in the model's picture.