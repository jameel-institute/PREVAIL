# Routine Coverage as the Model Gives It

Reported coverage is taken to differ from true coverage in three ways,
each an odds multiplier (see
[`adjust_coverage_odds()`](https://jameel-institute.github.io/PREVAIL/reference/adjust_coverage_odds.md)):

## Usage

``` r
adjust_routine_coverage(
  routine_coverage,
  years,
  disease,
  coverage_accuracy = 1,
  backfill_odds = 1,
  first_report_year = -Inf,
  dtp3_odds = NULL
)
```

## Arguments

- routine_coverage:

  Matrix from
  [`routine_dose_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/routine_dose_coverage.md)
  (years by dose, proportions).

- years:

  Model years (rows of `routine_coverage`).

- disease:

  Disease name.

- coverage_accuracy, backfill_odds:

  Odds multipliers on dose 1 from and before `first_report_year`.

- first_report_year:

  First year with reported coverage of dose 1.

- dtp3_odds:

  Odds multiplier on DTP3 coverage. `NULL` (default): 0.8 for diphtheria
  and pertussis, unused for measles.

## Value

Matrix like `routine_coverage` of coverage by dose (each dose's share of
the cohort, not conditional).

## Details

- `coverage_accuracy` on the odds of dose 1 from its first reported
  (WUENIC) year on. DHS card-plus-recall checks find WUENIC dose 1 close
  to survey coverage (MCV1 odds ratio 0.98, DTP1 1.03), so its default
  is 1; it is the country-level term a fit estimates.

- `backfill_odds` on the odds of dose 1 in years before the first
  report, which are back-filled by assumption
  ([`backfill_pre1980_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/backfill_pre1980_coverage.md));
  default 1.

- `dtp3_odds` on the odds of DTP3, fixed at 0.8 for diphtheria and
  pertussis: DHS surveys find marginal DTP3 coverage over-reported (odds
  ratio about 0.8 against WUENIC) while DTP1 is not (1.03). Adjusted
  DTP3 odds are the reported DTP3 odds times the dose-1 multiplier of
  the year (`coverage_accuracy` or `backfill_odds`) times `dtp3_odds`,
  capped at adjusted DTP1. The second DTP dose, which WUENIC does not
  report, stays midway between the first and third.

Every other dose (MCV2, DTP boosters) keeps its reported coverage among
those with the dose before it. Campaign coverage is not adjusted. The
matrix returned is each dose's share of the cohort; with `mcv2_reach`
above 0 part of MCV2 then goes to children without MCV1 when the rates
are built
([`build_vaccination_rates()`](https://jameel-institute.github.io/PREVAIL/reference/build_vaccination_rates.md),
[`mcv2_reach_split()`](https://jameel-institute.github.io/PREVAIL/reference/mcv2_reach_split.md)),
on top of these multipliers: `c1` is dose 1 after `coverage_accuracy` or
`backfill_odds`, and `c2` is that `c1` times the reported MCV2 coverage
among MCV1 recipients. Up to 0.2.0.9000 one `coverage_accuracy`
multiplied the odds of every routine dose in every year, back-filled or
not, and of every campaign.
