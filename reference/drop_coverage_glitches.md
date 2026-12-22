# Drop One-Year Drops in Reported Coverage

Booster coverage comes from administrative and official figures where
WUENIC has none, and some of these fall for a single year and recover
the next (Armenia's 4th diphtheria dose: 92\\ value less than half of
both the previous and the next year's value of the same dose is taken as
a reporting error and dropped, so the year is interpolated between its
neighbours.

## Usage

``` r
drop_coverage_glitches(routine)
```

## Arguments

- routine:

  Processed routine coverage with columns `year`, `dose_order` and
  `coverage`.

## Value

`routine` without the one-year drops.
