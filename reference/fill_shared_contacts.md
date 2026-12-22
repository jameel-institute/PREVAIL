# Fill in a Contact Matrix Shared by Every World

Every world of an ensemble carries the same contact matrix, twice (in
`inputs` and in `form`), and at single years of age that is by far the
largest thing in a saved run. An ensemble that was kept on disk may
therefore hold it on the first world alone. This puts it back on the
others, so that a saved ensemble can be written out again exactly as a
freshly run one would be.

## Usage

``` r
fill_shared_contacts(x)
```

## Arguments

- x:

  A `prevail_immunity_ensemble`.

## Value

The ensemble, with every world carrying a contact matrix.
