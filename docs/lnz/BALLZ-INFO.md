# [Ballz Info]

The list of a model's base ballz: one row per ball, giving its color, outline, fuzz, size, and texture. Every model is built from these ballz connected by lines. The first row is ball 0, the second row is ball 1, and so on, so the row's position *is* the ball's number. Most breed edits start here. Recoloring, resizing, outlines, fuzz, and textures all live in these rows.

## Format

```text
[Ballz Info]
color, outline_color, speckle, fuzz, outline, size, group, texture
```

Example:

```text
[Ballz Info]
105,	244,	-1,	0,	-1,	-5,	6,	1 ;L ankle
109,	244,	-1,	2,	-1,	0,	4,	1 ;L eyebrow1
245,	244,	-1,	0,	2,	1,	-1,	-1 ;L eye
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | color | Color | Ball fill color index from palette 0 to 255 |
| 1 | outline_color | Outline color | Ball outline color index from palette 0 to 255 |
| 2 | speckle | Speckle color | Has no visible effect in Petz 2 to 5. Leave it at -1 or 0 otherwise |
| 3 | fuzz | Fuzz | -1 = no fuzz, 0 = a little fuzz, 1+ more fuzz |
| 4 | outline | Outline type | -1 = no outline, 0 = a thin outline, 1 and up = thicker. -2 gives a relief edge instead of a hard line |
| 5 | size | Size | Ball size relative to its default for this breed: 0 = the normal size, negative = smaller, positive = larger |
| 6 | group | Group | Shared paint and inheritance behavior where -1 = no group. Ballz in the same group tend to change color together when painted or bred |
| 7 | texture | Texture | Ball texture index from [Texture List](TEXTURE-LIST.md) where -1 = no texture, 0 = the first row, 1 = the second, and so on |

## Ball numbers

Standard Catz and Dogz breeds have **67 base ballz**, numbered 0 to 66, matching [Num Ballz]. Babyz has **120 base ballz**, numbered 0 to 119. Added ballz from [Add Ball](ADD-BALL.md) continue the count after the base ballz.

Catz and Dogz use different maps. L and R mean the model's left and right side:

| # | Catz | Dogz |
|---|------|------|
| 0 | ankle L | ankle L |
| 1 | ankle R | eyebrow L1 |
| 2 | belly | eyebrow L2 |
| 3 | butt | eyebrow L3 |
| 4 | cheek L | ear L1 |
| 5 | cheek R | ear L2 |
| 6 | chest | ear L3 |
| 7 | chin | elbow L |
| 8 | ear L1 | eye L |
| 9 | ear L2 | finger L1 |
| 10 | ear R1 | finger L2 |
| 11 | ear R2 | finger L3 |
| 12 | elbow L | foot L |
| 13 | elbow R | hand L |
| 14 | eye L | iris L |
| 15 | eye R | jowl L |
| 16 | finger L1 | knee L |
| 17 | finger L2 | nostril L |
| 18 | finger L3 | shoulder L |
| 19 | finger R1 | hip L |
| 20 | finger R2 | toe L1 |
| 21 | finger R3 | toe L2 |
| 22 | hand L | toe L3 |
| 23 | hand R | wrist L |
| 24 | head | ankle R |
| 25 | hip L | eyebrow R1 |
| 26 | hip R | eyebrow R2 |
| 27 | iris L | eyebrow R3 |
| 28 | iris R | ear R1 |
| 29 | jaw | ear R2 |
| 30 | jowl L | ear R3 |
| 31 | jowl R | elbow R |
| 32 | knee L | eye R |
| 33 | knee R | finger R1 |
| 34 | knuckle L | finger R2 |
| 35 | knuckle R | finger R3 |
| 36 | neck | foot R |
| 37 | nose | hand R |
| 38 | shoulder L | iris R |
| 39 | shoulder R | jowl R |
| 40 | snout | knee R |
| 41 | sole L (foot) | nostril R |
| 42 | sole R (foot) | shoulder R |
| 43 | tail 1 (at the butt) | hip R |
| 44 | tail 2 | toe R1 |
| 45 | tail 3 | toe R2 |
| 46 | tail 4 | toe R3 |
| 47 | tail 5 | wrist R |
| 48 | tail 6 (tip) | belly |
| 49 | toe L1 | butt |
| 50 | toe L2 | chest |
| 51 | toe L3 | chin |
| 52 | toe R1 | head |
| 53 | toe R2 | jaw |
| 54 | toe R3 | neck |
| 55 | tongue 1 | nose |
| 56 | tongue 2 | snout |
| 57 | whisker L1 | tail 1 |
| 58 | whisker L2 | tail 2 |
| 59 | whisker L3 | tail 3 |
| 60 | whisker R1 | tail 4 |
| 61 | whisker R2 | tail 5 |
| 62 | whisker R3 | tail 6 |
| 63 | wrist L | tongue 1 |
| 64 | wrist R | tongue 2 |
| 65 | zorient | ztrans |
| 66 | ztrans | zorient |

Babyz map (0 to 119):

| # | Name | # | Name | # | Name |
|---|------|---|------|---|------|
| 0 | ankle L | 40 | eyebrow 2 R | 80 | mouth top R |
| 1 | ankle R | 41 | eyebrow 3 L | 81 | neck |
| 2 | arch L | 42 | eyebrow 3 R | 82 | nose 1 |
| 3 | arch R | 43 | eyebrow 4 L | 83 | nose 2 |
| 4 | belly | 44 | eyebrow 4 R | 84 | nose middle |
| 5 | bigtoe L | 45 | eyebrow 5 L | 85 | nostril L |
| 6 | bigtoe R | 46 | eyebrow 5 R | 86 | nostril R |
| 7 | bridge | 47 | finger index 1 L | 87 | origin |
| 8 | cheek L | 48 | finger index 1 R | 88 | palm 1 L |
| 9 | cheek R | 49 | finger index 2 L | 89 | palm 1 R |
| 10 | chest L | 50 | finger index 2 R | 90 | palm 2 L |
| 11 | chest R | 51 | finger middle 1 L | 91 | palm 2 R |
| 12 | chin 1 | 52 | finger middle 1 R | 92 | palm 3 L |
| 13 | chin 2 | 53 | finger middle 2 L | 93 | palm 3 R |
| 14 | chin 3 | 54 | finger middle 2 R | 94 | shoulder L |
| 15 | chin 4 | 55 | finger pinky 1 L | 95 | shoulder R |
| 16 | ear 1 L | 56 | finger pinky 1 R | 96 | temple L |
| 17 | ear 1 R | 57 | finger pinky 2 L | 97 | temple R |
| 18 | ear 2 L | 58 | finger pinky 2 R | 98 | thumb 1 L |
| 19 | ear 2 R | 59 | football 1 L | 99 | thumb 1 R |
| 20 | ear 3 L | 60 | football 1 R | 100 | thumb 2 L |
| 21 | ear 3 R | 61 | football 2 L | 101 | thumb 2 R |
| 22 | ear 4 L | 62 | football 2 R | 102 | toe index L |
| 23 | ear 4 R | 63 | head | 103 | toe index R |
| 24 | ear 5 L | 64 | heel L | 104 | toe middle L |
| 25 | ear 5 R | 65 | heel R | 105 | toe middle R |
| 26 | ear 6 L | 66 | hip L | 106 | toe pinky L |
| 27 | ear 6 R | 67 | hip R | 107 | toe pinky R |
| 28 | ear center L | 68 | iris L | 108 | tongue 1 |
| 29 | ear center R | 69 | iris R | 109 | under chin |
| 30 | elbow L | 70 | jock | 110 | upper lip 1 |
| 31 | elbow R | 71 | knee L | 111 | upper lip 2 |
| 32 | extra 1 | 72 | knee R | 112 | upper lip 3 |
| 33 | extra 2 | 73 | lower lip 1 | 113 | upper lip 4 |
| 34 | extra 3 | 74 | lower lip 2 | 114 | upper lip 5 |
| 35 | eye L | 75 | lower lip 3 | 115 | upper lip 6 |
| 36 | eye R | 76 | lower lip 4 | 116 | wrist L |
| 37 | eyebrow 1 L | 77 | lower lip 5 | 117 | wrist R |
| 38 | eyebrow 1 R | 78 | lower lip 6 | 118 | zorient |
| 39 | eyebrow 2 L | 79 | mouth top L | 119 | ztrans |

## Notes

- Individual breeds can differ slightly from the stock maps. When in doubt, trust the name comments in the file you are editing.
- Ballz 65 and 66 for Catz and Dogz, and 118 and 119 for Babyz, are orientation helpers. Leave them alone.
- The row count must match [Num Ballz]: 67 for Catz and Dogz, 120 for Babyz. Don't add or remove rows. To hide a ball, list it in [Omissions](OMISSIONS.md) instead.
- Hiding a ball by shrinking it to something like -999 causes glitches in offspring. Use [Omissions](OMISSIONS.md).
- The header comments for the fuzz and outline columns are identical and misleading (both describe outlines). The meanings in the table above are the correct ones.
- Group -1 freezes a ball: it cannot be painted and will not change in offspring, so it also blocks mutations breeders sometimes want.
- Outline colors other than black usually do not pass to offspring, with the exception of iris outlines.
- Size (column 5) is an offset from the breed's default size for that ball, not an absolute size.
- Eyes and whiskers have their own sections ([Eyes](EYES.md), [Whiskers]). Changing ball rows here does not remap them.

## Related sections

- [Add Ball](ADD-BALL.md): ballz you add on top of the base set, such as ears, tails, and decorations. Numbering continues after the base ballz.
- [Linez](LINEZ.md): the lines that connect ballz into a shape.
- [Paint Ballz](PAINT-BALLZ.md): spots and patches painted on ball surfaces.
- [Texture List](TEXTURE-LIST.md): the textures column 7 points into.
- [Omissions](OMISSIONS.md): hiding ballz without deleting rows.
- [Eyes](EYES.md): which ballz act as eyes and irises.
- [Move](MOVE.md) and [Project Ball](PROJECT-BALL.md): repositioning and anchoring ballz.
- [Color Info Override](COLOR-INFO-OVERRIDE.md), [Outline Color Override](OUTLINE-COLOR-OVERRIDE.md), [Fuzz Override](FUZZ-OVERRIDE.md), [Ball Size Override](BALL-SIZE-OVERRIDE.md): give one variation its own colors, outlines, fuzz, and sizes instead of the ones set here.
- [Num Ballz](NUM-BALLZ.md): the number of base ballz.
- [Whiskers](WHISKERS.md): the whisker lines built from these ballz.
