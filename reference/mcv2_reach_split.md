# Measles Dose 2 Among Children Without Dose 1

Splits a cohort's MCV2 coverage between children with and without MCV1.
Reported coverage of each dose is its share of the cohort, and up to
0.3.2 MCV2 went only to MCV1 recipients, so the share `1 - c1` never had
a routine dose. Second-dose and school-entry checks also reach children
who missed dose 1, and `mcv2_reach` (`u`) sets how far:
\$\$P(\mathrm{dose\\ 2} \mid \mathrm{no\\ dose\\ 1}) = u c_2, \quad
P(\mathrm{dose\\ 2} \mid \mathrm{dose\\ 1}) = \frac{c_2 - (1 - c_1) u
c_2}{c_1},\$\$ so that the cohort's MCV2 coverage stays `c2`. `u = 0` is
the nested model (dose 2 only after dose 1) and `u = 1` makes dose 2
independent of dose 1.

## Usage

``` r
mcv2_reach_split(c1, c2, reach)
```

## Arguments

- c1, c2:

  Coverage of dose 1 and dose 2, each a share of the cohort (vectors
  recycled together).

- reach:

  `u`, between 0 and 1.

## Value

A list with `catchup`, the cohort share given dose 2 without dose 1 (one
dose), `two`, the share with both doses, and `any`, the share with at
least one dose (`c1 + catchup`).

## Details

`P(dose 2 | dose 1)` is capped at 1. With `c2 <= c1`, as
[`routine_dose_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/routine_dose_coverage.md)
and
[`adjust_routine_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/adjust_routine_coverage.md)
always give, the cap never binds. If `c2 > c1` it would, and the doses
dose-1 holders cannot take go to children without dose 1:
`P(dose 2 | no dose 1) = max(u c2, (c2 - c1) / (1 - c1))`, which keeps
MCV2 coverage at `c2`.

A child with dose 2 but not dose 1 has had one dose: the model moves
them into the dose-1 strata (see
[`cohort_routine_rates()`](https://jameel-institute.github.io/PREVAIL/reference/cohort_routine_rates.md)).
