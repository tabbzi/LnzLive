# [Face Extension]

Moves the face ballz forward or backward, in pixels. A large positive value makes the nose jut forward a long way, and a very large negative value such as -50 can push the nose out of the back of the head.

## Format

```text
[Face Extension]
extension
```

Example:

```text
[Face Extension]
-2
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | extension | Extension | Pixels to move the face, positive forward and negative backward |

## Notes

- Not all ballz move with the nose, and when the head moves, ballz can slice through the [Linez](LINEZ.md) lines that join the nose to the head.
- LnzLive ignores this section on Babyz models.

## Related sections

- [Body Extension](BODY-EXTENSION.md): the same idea for the body.