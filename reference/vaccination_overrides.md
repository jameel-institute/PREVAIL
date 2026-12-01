# Documented Coverage Overrides From 1980

Antigen-specific coverage that replaces the WUENIC DTP series where it
does not measure the antigen modelled: United Kingdom and Ireland
diphtheria (WUENIC DTP3 follows pertussis uptake; diphtheria-containing
coverage was higher), and Swedish pertussis (no pertussis vaccine in
1979-1995). Used when routine coverage is prepared in
\[run_immunity_history()\]. Built by \`data-raw/pre1980_backfill.R\`.

## Usage

``` r
vaccination_overrides
```

## Format

A data frame with columns \`iso3\`, \`disease\`, \`dose_order\` (primary
doses 1 and 3), \`year\` and \`coverage_percent\` (anchor years,
interpolated linearly between), \`override_to\` (last year the override
can apply; WUENIC is used earlier where it reaches an override that
raises coverage) and \`source\`.

## Source

Sources are given by row in the \`source\` column.
