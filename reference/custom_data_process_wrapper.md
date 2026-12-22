# custom_data_process_wrapper

Load, Process, and Optionally Override All Model Input Data

## Usage

``` r
custom_data_process_wrapper(
  iso,
  disease,
  R0,
  cfr_off = TRUE,
  year_start = "",
  year_end = "",
  WHO_seed_switch = TRUE,
  aggregate_age = TRUE,
  new_age_breaks = c(0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80,
    Inf),
  transmission_history = c("circulating_years", "reported_cases_only",
    "transmission_only"),
  circulation_threshold = 2,
  reporting_fraction = 1,
  coverage_accuracy = 1,
  vaccine_waning = "default",
  coverage_source = c("wuenic", "median"),
  seed_floor = 10,
  dtp_boosters = TRUE,
  booster_since = "history",
  pertussis_vaccine = c("history", "schedule", "acellular", "whole_cell"),
  ap_history = PREVAIL::pertussis_ap_history,
  ap_protection_odds = 1,
  measles_waning_years = NULL,
  maternal_protection_months = NULL,
  measles_mcv1_efficacy = NULL,
  vaccine_duration_scale = 1,
  long_term_protection_odds = 1,
  infection_immunity_years = NULL,
  sia_reach = "dynamice",
  sia_never_reached = 0.077,
  sia_zero_dose_reach = 0.65,
  sia_max_coverage = 0.9,
  annual_ageing = FALSE,
  backfill_odds = 1,
  dtp3_odds = NULL,
  sia_never_reached_mix = 0,
  mcv2_reach = 0,
  introduction_years = PREVAIL::vaccination_introduction_years,
  booster_history = PREVAIL::dtp_booster_history,
  custom_migration = NA,
  custom_fertility = NA,
  custom_mortality = NA,
  custom_population = NA,
  custom_contact_matricies = NA,
  custom_routine_vaccination = NA,
  custom_sia_vaccination = NA,
  custom_disease_data = NA,
  custom_vaccination_schedule = NA,
  custom_disease_parameters = NA,
  custom_vaccine_parameters = NA
)
```

## Arguments

- iso:

  A 3-letter ISO country code identifying the country for analysis
  (e.g., "ETH" for Ethiopia).

- disease:

  A character string specifying the disease of interest (e.g.,
  "measles", "diphtheria", "pertussis").

- R0:

  The basic reproduction number while transmission is on (a single
  number).

- cfr_off:

  Logical; Sets the CFR to zero. Used when calculating current
  susceptibility as prior mortality rates will already include disease
  specific mortality.

- year_start:

  Optional numeric value specifying the first year of the simulation
  window. Default ("") uses the earliest available data year.

- year_end:

  Optional numeric value specifying the last year of the simulation
  window. Default ("") uses the latest available data year.

- WHO_seed_switch:

  Deprecated. `FALSE` (transmission throughout, as in 0.1.0) is now
  `transmission_history = "circulating_years"` with
  `circulation_threshold = 0`, and gives a warning.

- aggregate_age:

  Logical; aggregate data from single-year age groups into custom
  intervals (default TRUE).

- new_age_breaks:

  Numeric vector; breakpoints for age group aggregation. Default is c(0,
  5, ..., Inf).

- transmission_history:

  The assumption about how reported cases relate to true infections over
  the historical period: `"circulating_years"` (default),
  `"reported_cases_only"` (the assumption 0.1.0 made: case reporting is
  complete) or `"transmission_only"` (infections from the model alone,
  with importations). See the section below.

- circulation_threshold:

  Under `"circulating_years"`, the reported cases per million people per
  year at or above which the disease is taken to be circulating. Default
  2; 0 keeps transmission on throughout.

- reporting_fraction:

  Share of infections that are reported, used to scale the seeded
  infections (reported cases divided by this). A single number, or a
  vector named by year. Default 1.

- coverage_accuracy:

  Multiplier on the odds of being vaccinated, to represent true coverage
  differing from reported coverage. 1 (default) takes reported coverage
  at face value; 2 halves the unvaccinated share when coverage is high;
  0.5 roughly doubles it.

- vaccine_waning:

  `"default"` (no waning of measles vaccine protection; the vaccine
  parameter table for other diseases), `"table"` (the table for every
  disease, as in 0.1.0) or `"none"`. See
  [`resolve_vaccine_waning()`](https://jameel-institute.github.io/PREVAIL/reference/resolve_vaccine_waning.md).

- coverage_source:

  `"wuenic"` (default) or `"median"`; see
  [`process_vaccination_routine()`](https://jameel-institute.github.io/PREVAIL/reference/process_vaccination_routine.md).

- seed_floor:

  Minimum number of infections introduced each year under
  `"circulating_years"`. Default 10.

- dtp_boosters:

  Logical; for diphtheria and pertussis, give the booster doses in the
  country's WHO schedule as doses 4 to 6 (default `TRUE`). See
  [`dtp_booster_schedule()`](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_schedule.md).
  `FALSE` gives the three-dose primary series only, as in 0.2.0.

- booster_since:

  First year boosters are given before their coverage data start in
  2018: `"history"` (default) takes each booster's documented start year
  from
  [dtp_booster_history](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_history.md)
  (pertussis boosters in about 25 countries), and otherwise 1980 in
  high- and upper-middle-income countries and the first year of reported
  booster coverage in low- and lower-middle-income countries; a year
  applies to every booster. See
  [`booster_start_years()`](https://jameel-institute.github.io/PREVAIL/reference/booster_start_years.md)
  and
  [`backfill_booster_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/backfill_booster_coverage.md).

- pertussis_vaccine:

  `"history"` (default): whole-cell or acellular by birth cohort,
  whole-cell before the country's switch year in `ap_history` and the
  type of the current WHO schedule from then on (see
  [`pertussis_cohort_arrays()`](https://jameel-institute.github.io/PREVAIL/reference/pertussis_cohort_arrays.md);
  applied by
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md));
  `"schedule"`: the type of the current schedule for every cohort (see
  [`pertussis_vaccine_type()`](https://jameel-institute.github.io/PREVAIL/reference/pertussis_vaccine_type.md));
  or `"acellular"` or `"whole_cell"` for every cohort.

- ap_history:

  Years of the switch to acellular infant pertussis vaccine. Default
  [pertussis_ap_history](https://jameel-institute.github.io/PREVAIL/reference/pertussis_ap_history.md);
  a replacement table with columns `iso3` and `ap_from` can be passed.

- ap_protection_odds:

  Odds multiplier on acellular pertussis vaccine protection (short- and
  long-term, primary series and boosters). Default 1.

- measles_waning_years:

  Mean years of long-term measles vaccine protection, after one or two
  doses (the table's 500 by default, with waning off unless
  `vaccine_waning = "table"`). Giving a value turns measles waning on.
  Default `NULL`.

- maternal_protection_months:

  Months of maternal protection after birth, in place of the disease
  table's "age maternal protection ends" (measles 4, pertussis 2).
  Default `NULL` (the table).

- measles_mcv1_efficacy:

  Measles only: protection from a first dose given at 9-11 months and at
  12 months or older (short- and long-term), in place of the table's
  0.85 and 0.93; one number sets both. Default `NULL`.

- vaccine_duration_scale:

  Multiplier on every waning duration of vaccine protection in the
  vaccine parameter table (default 1). See
  [`vaccine_strata_parameters()`](https://jameel-institute.github.io/PREVAIL/reference/vaccine_strata_parameters.md).

- long_term_protection_odds:

  Multiplier on the odds of long-term vaccine protection (default 1).
  See
  [`vaccine_strata_parameters()`](https://jameel-institute.github.io/PREVAIL/reference/vaccine_strata_parameters.md).

- infection_immunity_years:

  Mean duration of infection-derived immunity in years, `Inf` for
  lifelong. `NULL` (default) uses the disease parameter table: lifelong
  for measles and diphtheria, 10 years for pertussis.

- sia_reach:

  Who campaigns reach: `"dynamice"` (default), the rule of the DynaMICE
  measles model of VIMC (doses at random among the target population
  except a never-reached share, `sia_never_reached`), or `"capped"`, the
  rule of the previous version (coverage capped at `sia_max_coverage`,
  zero-dose children reached at `sia_zero_dose_reach` times the coverage
  of vaccinated children). See
  [`sia_stratum_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/sia_stratum_coverage.md).

- sia_never_reached:

  Share of each cohort reached by campaigns only after everyone else
  (default 0.077, as DynaMICE). Used when `sia_reach = "dynamice"`.

- sia_zero_dose_reach:

  Reach of campaigns among children with no dose, relative to vaccinated
  children (default 0.65); repeated campaigns reach the same zero-dose
  children. `NA` gives campaigns the same reach in every stratum, as up
  to 0.2.0.9000. Used when `sia_reach = "capped"`.

- sia_max_coverage:

  Cap on campaign coverage (default 0.9, the level of post-campaign
  coverage surveys). Used when `sia_reach = "capped"`.

- annual_ageing:

  Logical; age birth cohorts once a year, everyone moving up one single
  year of age on 1 January (see
  [`age_cohorts()`](https://jameel-institute.github.io/PREVAIL/reference/age_cohorts.md)),
  instead of the model's daily exponential ageing, which spreads a
  cohort over ages (true age SD about the square root of age + 1). Needs
  single years of age (`aggregate_age = FALSE`), and a runner that does
  the yearly step
  ([`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
  does). Sets the model's ageing rate to 0, gives each age group from 1
  the mean of the death rates of its age and the age below (it holds
  people half a year younger than its WPP age through the year), and
  splits routine doses between the two calendar years of age in which a
  cohort reaches the scheduled age. Default `FALSE`.

- backfill_odds:

  Odds multiplier on dose-1 coverage in the years before its first
  report (back-filled by assumption; see
  [`backfill_pre1980_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/backfill_pre1980_coverage.md)).
  Default 1. `coverage_accuracy` applies from the first report on, to
  dose 1 only; see
  [`adjust_routine_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/adjust_routine_coverage.md).

- dtp3_odds:

  Odds multiplier on DTP3 coverage, on top of the dose-1 multiplier,
  with DTP3 capped at DTP1. `NULL` (default) is 0.8 for diphtheria and
  pertussis (DHS surveys find DTP3 over-reported, DTP1 not).

- sia_never_reached_mix:

  Between 0 (default) and 1: the never-reached share of each birth
  cohort is `(1 - u) * sia_never_reached + u * (1 - DTP1)`, with DTP1
  the country's WUENIC coverage in the birth year
  ([`never_reached_by_cohort()`](https://jameel-institute.github.io/PREVAIL/reference/never_reached_by_cohort.md)).

- mcv2_reach:

  Measles only, between 0 (default) and 1: how far the second routine
  dose (MCV2) reaches children who missed the first. Children without
  MCV1 get MCV2 with probability `mcv2_reach * c2`, and MCV1 recipients
  with `(c2 - (1 - c1) * mcv2_reach * c2) / c1`, so that MCV2 coverage
  stays `c2`; 0 gives MCV2 to MCV1 recipients only (as up to 0.3.2) and
  1 makes the two doses independent. A child with MCV2 but not MCV1 has
  one dose, given at the MCV2 age. See
  [`mcv2_reach_split()`](https://jameel-institute.github.io/PREVAIL/reference/mcv2_reach_split.md).

- introduction_years:

  Documented vaccine introduction years used by the pre-1980 back-fill.
  Default
  [vaccination_introduction_years](https://jameel-institute.github.io/PREVAIL/reference/vaccination_introduction_years.md);
  pass a replacement table with the same columns to use other years.

- booster_history:

  Documented DTP booster start years, used with
  `booster_since = "history"`. Default
  [dtp_booster_history](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_history.md);
  a replacement table with the same columns can be passed.

- custom_migration:

  Optional. Data frame to override default migration data.

- custom_fertility:

  Optional. Data frame to override default fertility data.

- custom_mortality:

  Optional. Data frame to override default mortality data.

- custom_population:

  Optional. Data frame to override default population (total) data.

- custom_contact_matricies:

  Optional. Data frame to override default contact matrix data.

- custom_routine_vaccination:

  Optional. Data frame to override default routine vaccination data.

- custom_sia_vaccination:

  Optional. Data frame to override default SIA vaccination data.

- custom_disease_data:

  Optional. Data frame to override default disease surveillance data.

- custom_vaccination_schedule:

  Optional. Data frame to override default vaccination schedule.

- custom_disease_parameters:

  Optional. Data frame to override default disease parameter values.

- custom_vaccine_parameters:

  Optional. Data frame to override default vaccine parameter values.

## Value

A named list containing structured parameters ready for use in the
PREVAIL dynamic transmission model.

## Details

This wrapper function loads internal datasets and processes them into
structured model input parameters for a specified country, disease, and
vaccine. Compared to `data_load_process_wrapper`, this function allows
users to override any internal demographic, vaccination, or disease
dataset with a custom data frame provided through the `custom_*`
arguments. All data are formatted appropriately for use in the dynamic
transmission model within PREVAIL.

Any `custom_*` argument can be used to override the corresponding
internal dataset with a user-supplied data frame. If provided (not NA),
these inputs are reformatted as needed and replace the matching internal
dataset for this model run.

If any `custom_*` argument is provided, it replaces the corresponding
PREVAIL internal dataset for that run. Demographic custom data is
reformatted with
[`reformat_demographic_data`](https://jameel-institute.github.io/PREVAIL/reference/reformat_demographic_data.md)
before use.

Demographic data (UN WPP) end before the present day; the last year with
data is carried forward to `year_end`. Routine coverage is likewise
carried forward from its last year with data.

The returned list also carries `history`, which is not used by the
model: the reporting assumption, reported cases, seeded infections and
transmission status by year, routine coverage and scheduled age by dose
and year, the boosters, the protection and waning assigned to each
vaccination stratum, and campaign coverage by year and single year of
age (`sia`, with `coverage_vaccinated` and `coverage_zero_dose` for the
vaccinated and unvaccinated strata).

## Reporting assumptions

WHO case reports badly under-count infections in most settings, but how
badly is not known. Until reporting fractions are estimated (for example
from seroprevalence surveys) the history has to be run under an
assumption, chosen with `transmission_history`:

- `"circulating_years"`:

  Reported cases are taken as evidence of whether the disease was
  circulating, not of how many infections there were. Transmission is on
  (at `R0`) in every year with at least `circulation_threshold` reported
  cases per million people, and in every year before reporting starts;
  it is off in years with fewer. A year with no report keeps the status
  of the year before. Pertussis is treated as circulating in every year,
  because it circulates everywhere whether or not it is reported.
  Reported cases (divided by `reporting_fraction`), and never fewer than
  `seed_floor` infections, are introduced on the first day of each year
  so that infection can return after fade-out. The number of infections
  is whatever the model implies. With `circulation_threshold = 0`
  transmission is on throughout (what `WHO_seed_switch = FALSE` meant in
  0.1.0).

- `"reported_cases_only"`:

  Case reporting and reported vaccination are taken as complete.
  Transmission runs at `R0` until the first year with a report (of any
  value, zero included) and is switched off from then on; after that the
  only infections are the reported cases (divided by
  `reporting_fraction`), introduced on the first day of each year. This
  is the assumption PREVAIL 0.1.0 made, with `reporting_fraction = 1`.

- `"transmission_only"`:

  Infections come from the model alone. Transmission is on at `R0` in
  every year and only `seed_floor` infections (importations) are
  introduced on the first day of each year; reported cases are not
  seeded and `reporting_fraction` is not used. Reported cases are kept
  in the summary, so the reporting fraction the run implies is reported
  cases over modelled infections.

A year with no report is not a year with no cases. Missing years between
two reported years take cases interpolated linearly between them, and
years after the last report carry the last reported value forward (as
routine coverage is carried forward); see
[`impute_missing_cases()`](https://jameel-institute.github.io/PREVAIL/reference/impute_missing_cases.md).
A reported zero stays zero. Years before the first report have no cases.
The imputed cases are seeded (and, under `"reported_cases_only"`, are
the only infections) in the same way as reported ones; whether
transmission is on is still set by reported cases only. Up to 0.2.0.9000
a missing year seeded no infections, as if zero cases had been reported.

Seeded infections enter the exposed compartment, placed across ages and
vaccination strata in proportion to the effective number of susceptibles
on the day.

`reporting_fraction` is where an estimated reporting level slots in:
seeded infections are the reported cases divided by it. It can be a
single number or a vector named by year (years without a name take the
value of the nearest named year).
