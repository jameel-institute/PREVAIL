# Documented Coverage Overrides From 1980

Antigen-specific coverage that replaces the WUENIC DTP series where it
does not measure the antigen modelled: United Kingdom and Ireland
diphtheria (WUENIC DTP3 follows pertussis uptake; diphtheria-containing
coverage was higher), and Swedish pertussis (no pertussis vaccine in
1979-1995). For measles: the second dose before its first WUENIC report
in Finland (to 2015), Sweden, Norway, Denmark and Great Britain
(`data-raw/measles_overrides_2026.csv`), indexed by the year the cohort
reaches PREVAIL's MCV2 age rather than the year it was given (a dose
given at 12 in Sweden in 1993 went to the cohort born 1981, which
reaches PREVAIL's age 7 in 1988); and German MCV1 in 1980-90, where
WUENIC appears to cover West Germany only (0.2 x 0.95 + 0.8 x WUENIC,
low confidence). Used when routine coverage is prepared in
[`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md).
Built by `data-raw/pre1980_backfill.R`.

## Usage

``` r
vaccination_overrides
```

## Format

A data frame with columns `iso3`, `disease`, `dose_order`, `year` and
`coverage_percent` (anchor years, interpolated linearly between),
`override_to` (last year the override can apply; WUENIC is used earlier
where it reaches an override that raises coverage) and `source`.

## Source

Sources are given by row in the `source` column.
