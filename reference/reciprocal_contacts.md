# Impose Reciprocity on a Contact Matrix

Replaces the contacts of each pair of groups by the mean of the two
directions, so that the total contacts between them agree: \\N_i C\_{ij}
= N_j C\_{ji}\\. Rows of empty groups are left as they are (nobody is in
them).

## Usage

``` r
reciprocal_contacts(C, pop)
```

## Arguments

- C:

  Square matrix of contacts (row: the person making them).

- pop:

  Population of each group.

## Value

The reciprocal matrix.
