# Measles Dose-1 Protection by Age at MCV1

The vaccine table has two first-dose rows: MCV1 given at 9-11 months
(protection 0.85) and at 12 months or later (0.93). This keeps the row
for the country's scheduled MCV1 age. Tables with one first-dose row are
returned as they are.

## Usage

``` r
select_measles_dose1(vaccine_parameters, mcv1_age)
```

## Arguments

- vaccine_parameters:

  Vaccine parameter table for measles.

- mcv1_age:

  Scheduled age of MCV1 in years.

## Value

The table with one set of dose-1 rows.
