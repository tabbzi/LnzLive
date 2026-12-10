# [Num Ballz]

Tells the game how many base ballz the breed has. Catz and Dogz are expected to have 67, and Babyz files carry 120.

## Format

```text
[Num Ballz]
count
```

Example:

```text
[Num Ballz]
67
```

## Columns

| # | ID | Name | Description |
|---|-----|------|-------------|
| 0 | count | Count | The number of base ballz, 67 for Catz and Dogz and 120 for Babyz |

## Notes

- The game expects 16 ballz for mice and cockroach breeds, which use different shape files.
- Changing the number makes the game fit the ballz into the shape stored in the breed's .scp, .bhd, and .bdt files, with bizarre results.
- LnzLive does not read this section.

## Related sections

- [Ballz Info](BALLZ-INFO.md): the base ballz themselves.