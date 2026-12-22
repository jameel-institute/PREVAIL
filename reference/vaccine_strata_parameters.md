# Vaccine Protection and Waning by Vaccination Stratum

Assigns the protection and waning values of the vaccine parameter table
to the model's vaccination strata.

## Usage

``` r
vaccine_strata_parameters(
  vaccine_parameters,
  n_vacc,
  vaccine_waning = TRUE,
  n_primary = NULL,
  duration_scale = 1,
  long_term_protection_odds = 1
)
```

## Arguments

- vaccine_parameters:

  Vaccine parameter table for one disease, with columns `parameter`,
  `value`, `dose`.

- n_vacc:

  Number of vaccination strata in the model.

- vaccine_waning:

  Logical; if `FALSE` vaccine protection does not wane (both waning
  rates are zero and everyone stays in the short-term stratum of their
  last dose).

- n_primary:

  Number of doses in the primary series (3 for DTP): doses without their
  own row take the table's first row if primary and its last otherwise.
  `NULL` (measles): each dose takes its own row, or the first row if it
  has none.

- duration_scale:

  Multiplier on every waning duration in the table. Default 1.

- long_term_protection_odds:

  Multiplier on the odds of long-term protection. Default 1.

## Value

A list with `protection`, `short_term_waning` and `long_term_waning`
(vectors of length `n_vacc`; waning as daily probabilities) and `table`,
a data frame describing each dose.

## Details

The model has one unvaccinated stratum (1) and two strata per dose. Dose
`d` is given into its short-term stratum (index `2d + 1`), which wanes
at `short_term_waning` into its long-term stratum (index `2d`), which in
turn wanes at `long_term_waning` to unvaccinated. So short-term
protection belongs on the odd strata and long-term protection on the
even strata. A waning duration of `Inf` means no waning: diphtheria's
long-term strata never return to unvaccinated.

In 0.1.0 the two were swapped, the row of the table was chosen by
comparing the stratum index (not the dose) with the table's `dose`, so
that both measles doses used the second-dose row and one pertussis
stratum was given the sum of two rows (a protection of 1.75), and a
single waning rate (the slowest in the table) was used for every
stratum.

A dose takes the table row tagged with its own number where there is
one. For measles (rows 1 and 2) that is every dose. For DTP the `dose`
tag is the number of doses received when the estimate applies
(diphtheria 3, 4 and 5; pertussis 3 and 5). A dose without its own row
takes the first row if it is one of the `n_primary` primary doses and
the last row if it is a booster (doses 4 to 6, see
[`dtp_booster_schedule()`](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_schedule.md)):
diphtheria doses 1 and 2 take the three-dose row and dose 6 the
five-dose row, pertussis dose 4 the booster row. That overstates
protection after one or two primary doses; values for partial courses
belong in the table as their own rows, not in code.

`duration_scale` multiplies every waning duration (short- and long-term)
and `long_term_protection_odds` multiplies the odds of long-term
protection, so that fitting can vary waning and long-term protection
with one number each, keeping the differences between doses in the
table.
