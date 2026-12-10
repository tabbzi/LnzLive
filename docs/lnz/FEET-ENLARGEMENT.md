# [Feet Enlargement]

Resizes the feet. It works the same way as [Head Enlargement](HEAD-ENLARGEMENT.md): the first value is the percent enlargement and the second balances vector expansion against ball size increase.

## Format

```text
[Feet Enlargement]
percent
balance
```

Example:

```text
[Feet Enlargement]
102
0
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | percent | Percent | The total foot extension percentage |
| 1 | balance | Balance | Balances vector expansion against ball size increase |

## Notes

- Stock files use 100 and 0 for no change.
- LnzLive uses this section to scale the hands of Babyz models.

## Related sections

- [Head Enlargement](HEAD-ENLARGEMENT.md): the same two values for the head.