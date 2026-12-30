# [Leg Extension]

Changes the length of the front and hind legs, in the game's own units. The first value is the front leg and the second is the hind leg. The foot stays planted while the leg stretches, so a positive value lifts that end of the body and a negative value sinks it toward the ground.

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
| 0 | front | Front | Length added to the front leg |
| 1 | hind | Hind | Length added to the hind leg |

## Notes

- A front value lifts the shoulders, chest, and head with the legs; a hind value lifts the rear of the body and the tail.
- LnzLive ignores this section on Babyz models.

## Related sections

- [[Default Scales]](DEFAULT-SCALES.md)
- [[Head Enlargement]](HEAD-ENLARGEMENT.md)
- [[Face Extension]](FACE-EXTENSION.md)
- [[Ear Extension]](EAR-EXTENSION.md)
- [[Body Extension]](BODY-EXTENSION.md)
- [[Leg Extension]](LEG-EXTENSION.md)
- [[Feet Enlargement]](FEET-ENLARGEMENT.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!
