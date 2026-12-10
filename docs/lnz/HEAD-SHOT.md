# [Head Shot]

A snapshot of the head pose for the picture the game shows. It has no noticeable effect on the live model. For Oddballz users this is the same idea as [Get Info], the animation loop that plays in the Get Info dialog.

## Format

```text
[Head Shot]
frame number
rotation
roll
tilt
head rotation
head tilt
head cock
right eyelid height, left eyelid height
right eyelid tilt, left eyelid tilt
X, Y eye target
```

Example:

```text
[Head Shot]
0
42
0
0
-42
-3
10
29 29
17 17
0 0
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | frame | Frame | The frame number |
| 1 | rotation | Rotation | The rotation |
| 2 | roll | Roll | The roll |
| 3 | tilt | Tilt | The tilt |
| 4 | head_rotation | Head Rotation | The head rotation |
| 5 | head_tilt | Head Tilt | The head tilt |
| 6 | head_cock | Head Cock | The head cock |
| 7 | eyelid_height | Eyelid Height | The right and left eyelid heights |
| 8 | eyelid_tilt | Eyelid Tilt | The right and left eyelid tilts |
| 9 | eye_target | Eye Target | The X and Y eye target |

## Notes

- Each line holds one value, except the last three lines, which hold a pair.
- Changing the head rotation or tilt amounts gives flexible or inflexible results in the picture.
- The eyelids in the picture can be altered too.
- The model's picture can be made to look totally different from the model itself.
- LnzLive does not read this section.

## Related sections

- [Head Rotation Limits](HEAD-ROTATION-LIMITS.md): the rotation limit section.
- [Head Tilt Limits](HEAD-TILT-LIMITS.md): the tilt limit section.