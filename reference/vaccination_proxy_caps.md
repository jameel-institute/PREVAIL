# Documented Limits on a Proxy Country's Coverage

Upper limits on the coverage a country borrows from its proxy
([vaccination_country_proxies](https://jameel-institute.github.io/PREVAIL/reference/vaccination_country_proxies.md))
before its own first report, where its own coverage is documented to
have been lower (see
[`borrow_proxy_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/borrow_proxy_coverage.md)).
South Sudan takes Sudan's national coverage before 2007, but the 2006
Southern Sudan Household Health Survey found 43.6\\ 24.0\\ by card),
against 55\\ values (2007: DTP1 35\\ values, so it follows Sudan's lower
coverage of the 1980s and holds the survey level from when Sudan's rises
above it. Built by `data-raw/pre1980_backfill.R` from
`data-raw/proxy_coverage_caps.csv`.

## Usage

``` r
vaccination_proxy_caps
```

## Format

A data frame with columns `iso3`, `disease`, `dose_order`,
`coverage_percent`, `source` and `note`.

## Source

Government of Southern Sudan Ministry of Health and Southern Sudan
Centre for Census, Statistics and Evaluation. Southern Sudan Household
Health Survey 2006 report, Table CH.1; Mbabazi et al. Pan Afr Med J
2013;16:110.
