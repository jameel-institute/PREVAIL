# Vaccine Efficacy and Duration Parameters

Dose-specific efficacy and duration estimates for measles, diphtheria,
and pertussis.

## Usage

``` r
vaccine_parameters
```

## Format

A data frame with columns:

- vaccine: Vaccine name (`DTwP`: whole-cell pertussis primary series)

- disease: Disease name

- parameter: Parameter name

- value: Value of parameter

- unit: Unit of measurement

- dose: Dose number

- source: Source of the row

## Source

Literature estimates from peer-reviewed sources

## Details

For diphtheria and pertussis, `dose` is the number of doses received
when the estimate applies (see
[`vaccine_strata_parameters()`](https://jameel-institute.github.io/PREVAIL/reference/vaccine_strata_parameters.md)).
Pertussis has a three-dose primary series row (3) and a booster row (5).
Diphtheria has rows for three doses (the primary series), four doses
(one booster) and five or more, built by
`data-raw/immunity_parameters.R`: the short-term stratum is antitoxin at
or above 0.1 IU/mL, lasting on average 2.5, 10.3 and 25.1 years divided
by log(2) (the time for the geometric mean to fall below 0.1 IU/mL,
Kitamura et al. 2022, so that half have left by then); the long-term
stratum is basic protection, which does not wane back to unvaccinated,
with long-term protection 0.5, 0.7 and 0.9 (the share still at or above
0.01 IU/mL; Kitamura et al. 2022, Hammarlund et al. 2016). The pertussis
rows tagged `DTP` come from studies of acellular vaccine. The rows
tagged `DTwP` are the primary series of whole-cell vaccine, used where
the country's schedule is whole-cell (see
[`select_pertussis_vaccine()`](https://jameel-institute.github.io/PREVAIL/reference/select_pertussis_vaccine.md)):
the same protection as acellular (WHO position paper 2015) with the
waning durations doubled (acellular priming roughly doubled the odds of
pertussis against whole-cell priming, Schwartz et al. 2016; vaccine
immunity lasts 4 to 12 years, Wendelboe et al. 2005). These whole-cell
values are provisional, meant to be estimated by fitting to serosurveys.
Sources of the other rows are in the second sheet of
`inst/extdata/data-raw/vaccine_protection.xlsx`; the `source` column
says which.
