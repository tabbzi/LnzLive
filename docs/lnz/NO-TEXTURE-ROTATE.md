# [No Texture Rotate]

Stops the listed ballz from rotating their texture as the model turns. One ball number per line.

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
| 1 | use_quadrants | Quadrants (optional) | A second value LnzLive reads; 1 switches the ball to quadrant texture mapping |

## Notes

- The game rotates ball textures as the model turns; listing a ball here stops that rotation for it.
- It helps stabilize ballz that look disconnected because of their [Texture List](TEXTURE-LIST.md) settings.
- LnzLive reads an optional second value on each line; 1 switches the ball to quadrant texture mapping.

## Related sections

- [Texture List](TEXTURE-LIST.md): the texture settings this section stabilizes.
- [Ballz Info](BALLZ-INFO.md): the ball numbers.