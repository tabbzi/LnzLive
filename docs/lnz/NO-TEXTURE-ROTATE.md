# [No Texture Rotate]

Stops the listed ballz from rotating their texture as the model turns. One ball number per line. Quadrants are a modded feature unique to certain versions of PetzA.

## Format

```text
[No Texture Rotate]
ball[, use_quadrants]
```

Example:

```text
[No Texture Rotate]
162
163
164
68 ;irisL is textured!
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | ball | Ball | The ball whose texture rotation stops |
| 1 | use_quadrants | Quadrants (optional) | Optional, modded feature unique to certain PetzA versions; 1 = quadrant mapping: the texture is split into four sections, and as the model turns the ball shows different sections instead of the whole texture sliding |

## Notes

- In LnzLive, Texture Editor has a Show Quadrant Guides overlay shows the four sections for quadrants
- The game rotates ball textures as the model turns; listing a ball here stops that rotation for it.

## Related sections

- [[Texture List]](TEXTURE-LIST.md)
- [[Ballz Info]](BALLZ-INFO.md)

## Credits

Adapted from information compiled by members of the P.F. Magic game communities, especially Carolyn Horn of Carolyn's Creations, ButterflyChaser of ButterflyFieldz, and Reflet and members of the Petz Hacking and Modding server on Discord for their hard work in deciphering how LNZ renders in game, as well as personal hexing experience and how LnzLive handles LNZ data to render models. For more help in hexing using these LNZ sections, please reach out online in Petz or Babyz forums and servers!

Prism of Ratshack created the quadrants mod feature of PetzA, and more information on how to hex using quadrants can be found here: https://ratshack.neocities.org/text/petz/transparency/transparencyguide
