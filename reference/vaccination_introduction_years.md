# Documented Country Vaccine Introduction Years

Years in which routine (or mass) vaccination started with the first dose
(`dose` 1), or the second measles dose (`dose` 2), for countries where
the evidence is of high or medium confidence. First-dose years replace
the introduction year of
[vaccination_pre1980_doc](https://jameel-institute.github.io/PREVAIL/reference/vaccination_pre1980_doc.md);
second-dose years start the MCV2 back-fill (see
[`backfill_pre1980_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/backfill_pre1980_coverage.md)).
Built by `data-raw/pre1980_backfill.R` from the measles, diphtheria and
pertussis history files, with national diphtheria and pertussis starts
found since in `data-raw/dtp_introduction_years.csv` (diphtheria: France
1938, Australia 1940, New Zealand 1941, Japan 1948, Denmark 1950, Norway
1952; pertussis: Australia 1942, New Zealand 1960, Denmark 1961), and
overridden where `data-raw/introduction_years_2026.csv` (a literature
search for countries whose first WUENIC report is after 1980) has a
high- or medium-confidence year: for example measles in Denmark from
1987 (MMR), Luxembourg 1986, Belgium 1985, Switzerland 1976 and Austria
1974.

## Usage

``` r
vaccination_introduction_years
```

## Format

A data frame with columns `iso3`, `disease`, `dose`,
`introduction_year`, `confidence` (`"high"` or `"medium"`), `source`,
`note` and `fell_before_first_report` (pertussis coverage fell after a
1970s vaccine scare, so the 1970 coverage of the doc is kept above the
first reported value: Great Britain, Ireland, Sweden, West Germany).

## Source

Sources are given by row in the `source` column.
