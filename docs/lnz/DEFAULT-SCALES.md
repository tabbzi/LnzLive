# [Default Scales]

Sets the overall size of the model. The first value is the model scale and the second is the ball scale, and the ratio between them matters.

## Format

```text
[Default Scales]
model_scale
ball_scale
```

Example:

```text
[Default Scales]
114
118
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | model_scale | Model scale | Scales the whole model, smaller values for a smaller model |
| 1 | ball_scale | Ball scale | Scales the ballz |

## Notes

- A small model scale with a large ball scale gives a cute ball; reversed, it gives a ghostly skeleton.
- 0 and 0 makes the model completely invisible.
- Adults below 75 and 75 tend to make offspring grow up at 75 and 75.
- Young files can go as low as 45 and 45 or 48 and 48 and still pass the values on.
- Adults above 170 and 170 force offspring to be smaller.
- LnzLive rejects a first value of 0 and keeps the previous model.
- LnzLive falls back to 100 and 130 when the section is missing.

## Related sections

- [Head Enlargement](HEAD-ENLARGEMENT.md): local head resizing.
- [Feet Enlargement](FEET-ENLARGEMENT.md): local foot resizing.