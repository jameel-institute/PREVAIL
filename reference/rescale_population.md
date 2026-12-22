# Rescale the Model Population to WPP by Age

Multiplies the susceptible and recovered compartments of each age group
by the same factor, so that the age group's total matches `target` and
the shares within it (vaccination strata, immunity) are unchanged. The
compartments of people infected now (exposed and infectious, a tiny
share) are left in whole people. Age groups with nobody in them are left
empty.

## Usage

``` r
rescale_population(sys, index, target)
```

## Arguments

- sys:

  A dust2 system of `transmission_model()` with one particle.

- index:

  Its state index
  ([`dust2::dust_unpack_index()`](https://mrc-ide.github.io/dust2/reference/dust_unpack.html)).

- target:

  Population by age group.

## Value

The total population before rescaling over the target total, invisibly.

## Details

The model's population drifts from UN WPP: deaths, births and net
migration are applied as rates to the model's own population (net
migration spread over all ages in proportion to their size), so errors
build up over the 70-odd years of a historical run (with single years of
age by 2023: India +26\\ -5\\ rescales each 1 January to WPP,
interpolated from the 1 July estimates and projections of the years
either side.
