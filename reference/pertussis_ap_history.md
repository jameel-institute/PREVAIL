# Year of the Switch to Acellular Pertussis Vaccine

The first year acellular pertussis vaccine was used for the infant
series, by country, used to split recent pertussis doses and vaccinated
birth cohorts into whole-cell and acellular (see
[`recent_doses()`](https://jameel-institute.github.io/PREVAIL/reference/recent_doses.md)
and
[`pertussis_cohort_arrays()`](https://jameel-institute.github.io/PREVAIL/reference/pertussis_cohort_arrays.md)).
Countries without a row keep the vaccine type of their latest WHO
schedule in every year. Built by `data-raw/pertussis_ap_history.R` from
the pertussis vaccination history notes and the 2026 literature search
(`data-raw/introduction_years_2026.csv`), which adds Croatia from 2008
(when acellular vaccine replaced whole-cell for the whole infant
series), and Greece from 1997 (Makis et al. 2017; one review gives
1995).

## Usage

``` r
pertussis_ap_history
```

## Format

A data frame with columns `iso3`, `ap_from`, `confidence` and `source`.

## Source

Sources are given by row in the `source` column.
