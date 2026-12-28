# [Head Shot]

A snapshot of the head pose for the adoption picture in game.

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

| # | ID | Name |
|---|-----|------|
| 0 | frame | Frame |
| 1 | rotation | Rotation |
| 2 | roll | Roll |
| 3 | tilt | Tilt |
| 4 | head_rotation | Head rotation |
| 5 | head_tilt | Head tilt |
| 6 | head_cock | Head cock |
| 7 | eyelid_height | Eyelid height R/L |
| 8 | eyelid_tilt | Eyelid tilt R/L |
| 9 | eye_target | Eye target X/Y |

## Notes

- LnzLive does not read this section, but can set it using the Capture Head Shot function!

## Related sections

- [[Head Rotation Limits]](HEAD-ROTATION-LIMITS.md)
- [[Head Tilt Limits]](HEAD-TILT-LIMITS.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
