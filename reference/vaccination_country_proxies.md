# Parent, Predecessor or Neighbour of Countries Without Their Own Data

Territories, successor states and countries the World Bank does not
classify, each with the country used in its place. A country takes its
proxy's WHO region or income group where it has none (see
[`country_region_income()`](https://jameel-institute.github.io/PREVAIL/reference/country_region_income.md)),
and its proxy's routine coverage of a dose in the years before its own
first report of that dose (see
[`borrow_proxy_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/borrow_proxy_coverage.md)):
Montenegro and Kosovo from Serbia, South Sudan from Sudan, Timor-Leste
from Indonesia, territories from their parent state, and Andorra,
Liechtenstein, the Holy See and Western Sahara from a neighbour. Built
by `data-raw/pre1980_backfill.R` from `data-raw/country_proxies.csv`.

## Usage

``` r
vaccination_country_proxies
```

## Format

A data frame with columns `iso3`, `proxy_iso3`, `relation` (state in
free association, successor state, territory or neighbour) and `note`.

## Source

Political status as listed in the UN M49 standard and the WHO country
list.
