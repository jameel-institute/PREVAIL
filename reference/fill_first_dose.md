# Fill a Missing First DTP Dose From the Third

Some countries report DTP3 for years in which they report no DTP1
(Sierra Leone and Liberia before 1999, Hong Kong, Macao and Bermuda
before 2000-01). Without this, dose 1 would be zero before its first
report and, as no dose exceeds the one before it, dose 3 would be zeroed
too. In those years dose 1 takes the coverage of dose 3: everyone with a
third dose had a first, so this is a lower bound.

## Usage

``` r
fill_first_dose(routine)
```

## Arguments

- routine:

  Processed routine coverage with columns `year`, `dose_order` and
  `coverage`.

## Value

`routine` with dose 1 rows added before its first report.
