# Format Case and Vaccination Parameters for Model Input (Including Pre-1980)

Wrapper function that prepares all time-varying parameters for use in an
age-, vaccine-, and risk-structured infectious disease model, including
extrapolated vaccination coverage prior to 1980 if available.

## Usage

``` r
case_vaccine_to_param(
  demog_data,
  processed_vaccination,
  processed_vaccination_sia,
  processed_case,
  vaccination_schedule,
  vaccination_pre1980,
  vaccine_parameters,
  disease_parameters,
  custom_routine_vaccination = NA,
  custom_sia_vaccination = NA,
  disease = NULL,
  R0 = 1,
  processed_case_reports = processed_case,
  transmission_history = "circulating_years",
  circulation_threshold = 2,
  reporting_fraction = 1,
  seed_floor = 10,
  coverage_accuracy = 1,
  vaccine_waning = "default",
  boosters = NULL,
  booster_since = 1980,
  vaccine_duration_scale = 1,
  long_term_protection_odds = 1,
  infection_immunity_years = NULL,
  sia_reach = "dynamice",
  sia_never_reached = 0.077,
  sia_zero_dose_reach = 0.65,
  sia_max_coverage = 0.9,
  backfill_odds = 1,
  dtp3_odds = NULL,
  sia_never_reached_mix = 0,
  mcv2_reach = 0,
  introduction_years = PREVAIL::vaccination_introduction_years,
  routine_vaccination = PREVAIL::WHO_vaccination_routine,
  pertussis_tables = NULL,
  pertussis_current = NA_character_,
  ap_switch_year = NA_real_,
  ap_protection_odds = 1
)
```

## Arguments

- demog_data:

  Output list from
  [`process_demography()`](https://jameel-institute.github.io/PREVAIL/reference/process_demography.md).

- processed_vaccination:

  Data frame of routine vaccine coverage.

- processed_vaccination_sia:

  Data frame of SIA coverage.

- processed_case:

  WHO case reports processed for the country of interest (years with
  cases).

- vaccination_schedule:

  Full WHO vaccine schedule data frame.

- vaccination_pre1980:

  No longer used (the back-fill uses
  [vaccination_pre1980_doc](https://jameel-institute.github.io/PREVAIL/reference/vaccination_pre1980_doc.md));
  kept so that calls do not change.

- vaccine_parameters:

  Data frame of vaccination parameters.

- disease_parameters:

  Data frame of disease parameters.

- custom_routine_vaccination:

  Data frame or NA indicating custom routine vaccination.

- custom_sia_vaccination:

  Data frame or NA indicating custom sia vaccination.

- disease:

  Disease name. If `NULL` it is taken from the case data.

- R0:

  Basic reproduction number while transmission is on.

- processed_case_reports:

  WHO case reports including years with zero cases. Defaults to
  `processed_case`.

- transmission_history, circulation_threshold, reporting_fraction,
  seed_floor:

  Passed to
  [`build_transmission_history()`](https://jameel-institute.github.io/PREVAIL/reference/build_transmission_history.md).

- coverage_accuracy, backfill_odds, dtp3_odds:

  Odds multipliers on routine coverage; see
  [`adjust_routine_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/adjust_routine_coverage.md).

- vaccine_waning:

  Passed to
  [`resolve_vaccine_waning()`](https://jameel-institute.github.io/PREVAIL/reference/resolve_vaccine_waning.md).

- boosters:

  DTP booster doses from
  [`dtp_booster_schedule()`](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_schedule.md),
  or `NULL`. They are doses 4 onwards, given at their scheduled age,
  with coverage filled in before 2018 by
  [`backfill_booster_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/backfill_booster_coverage.md).

- booster_since:

  Passed to
  [`backfill_booster_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/backfill_booster_coverage.md).

- vaccine_duration_scale, long_term_protection_odds:

  Passed to
  [`vaccine_strata_parameters()`](https://jameel-institute.github.io/PREVAIL/reference/vaccine_strata_parameters.md).

- infection_immunity_years:

  Mean duration of infection-derived immunity in years (`Inf` for
  lifelong), or `NULL` (default) for the disease parameter table's
  `natural immunity waning period`.

- sia_reach, sia_never_reached, sia_zero_dose_reach, sia_max_coverage:

  Passed to
  [`sia_stratum_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/sia_stratum_coverage.md)
  as `rule`, `never_reached`, `zero_dose_reach` and `max_coverage`.

- sia_never_reached_mix:

  Mix `u` between `sia_never_reached` and 1 - DTP1; see
  [`never_reached_by_cohort()`](https://jameel-institute.github.io/PREVAIL/reference/never_reached_by_cohort.md).

- mcv2_reach:

  Measles only: how far dose 2 reaches children without dose 1 (0 to 1);
  see
  [`mcv2_reach_split()`](https://jameel-institute.github.io/PREVAIL/reference/mcv2_reach_split.md).
  Here it only tells the campaign rule
  ([`sia_stratum_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/sia_stratum_coverage.md))
  who has no routine dose.

- introduction_years:

  Table of documented introduction years, like
  [vaccination_introduction_years](https://jameel-institute.github.io/PREVAIL/reference/vaccination_introduction_years.md),
  used by the pre-1980 back-fill
  ([`backfill_pre1980_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/backfill_pre1980_coverage.md)).

- routine_vaccination:

  WHO routine coverage (for DTP1 in
  [`never_reached_by_cohort()`](https://jameel-institute.github.io/PREVAIL/reference/never_reached_by_cohort.md)).

- pertussis_tables:

  For pertussis typed by birth cohort, the vaccine tables of both
  vaccines (`acellular`, `whole_cell`, from
  [`select_pertussis_vaccine()`](https://jameel-institute.github.io/PREVAIL/reference/select_pertussis_vaccine.md)),
  else `NULL`.

- pertussis_current:

  The type in the current schedule, `"ap"` or `"wp"`.

- ap_switch_year:

  First year of acellular infant vaccine, or `NA`.

- ap_protection_odds:

  Odds multiplier on acellular pertussis protection (short- and
  long-term).

## Value

A named list of parameters including the routine coverage and dose ages,
SIA coverage, protection and waning by stratum, the time-varying R0 and
the seeding inputs.
