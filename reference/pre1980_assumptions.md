# Introduction Year, 1970 Coverage and Starting Coverage for a Country

Looks up the method doc row for the country's WHO region and income
group (see
[`country_region_income()`](https://jameel-institute.github.io/PREVAIL/reference/country_region_income.md)),
and replaces its introduction year with a documented country year where
there is one. For diphtheria and pertussis a doc introduction year after
`epi_start` (1974, when the Expanded Programme on Immunization began
with DTP among its first vaccines) is moved to `epi_start`, so that
coverage rises over at least six years before a 1980 first report, as in
EPI50 (Shattock et al. Lancet 2024;403:2307-16), rather than from 0 to
70-90\\ (Malaysia, Fiji, Sri Lanka, Tonga, Tuvalu, whose doc year is
1977-78).

## Usage

``` r
pre1980_assumptions(
  disease,
  iso,
  doc,
  introduction_years,
  proxies = PREVAIL::vaccination_country_proxies,
  epi_start = 1974
)
```

## Arguments

- disease:

  Disease name (lowercase).

- iso:

  3-letter ISO country code.

- doc:

  Table like
  [vaccination_pre1980_doc](https://jameel-institute.github.io/PREVAIL/reference/vaccination_pre1980_doc.md).

- introduction_years:

  Table like
  [vaccination_introduction_years](https://jameel-institute.github.io/PREVAIL/reference/vaccination_introduction_years.md).

- proxies:

  Table like
  [vaccination_country_proxies](https://jameel-institute.github.io/PREVAIL/reference/vaccination_country_proxies.md).

- epi_start:

  Latest doc introduction year for diphtheria and pertussis.

## Value

A list with `introduction_year`, `coverage_1970` and `starting_coverage`
(percent), `fell_before_first_report`, and `later_doses`, the documented
introduction years of later doses named by dose (MCV2), or `NULL` if the
country has no WHO region or income group or the doc has no row for it.
