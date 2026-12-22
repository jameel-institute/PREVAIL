# Last Slice of a Parameter Along its Final (Time) Dimension

Several model parameters (births, deaths, migration, the population) are
stored by year as the last dimension of an array. This returns the final
year, flattened, with the first dimension varying fastest.

## Usage

``` r
last_time_slice(a)
```

## Arguments

- a:

  An array or matrix whose last dimension is time.

## Value

A numeric vector.
