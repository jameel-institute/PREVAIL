# Fill in Missing Years of Case Reports

WHO case reports have gaps: a country that reports in most years may not
report in some. A gap is not zero cases. Missing years between two
reported years are interpolated linearly between them; missing years
after the last report take the last reported value. Reported values,
including zeros, are kept, and years before the first report stay
missing.

## Usage

``` r
impute_missing_cases(reported)
```

## Arguments

- reported:

  Reported cases by consecutive year, \`NA\` where nothing was reported.

## Value

The cases with gaps filled, the same length as \`reported\`.
