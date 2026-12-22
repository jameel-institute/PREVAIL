# data_load_process_wrapper

Load and Process All Model Input Data

## Usage

``` r
data_load_process_wrapper(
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
  ...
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

  Deprecated. `FALSE` is now
  `transmission_history = "circulating_years"` with
  `circulation_threshold = 0` (transmission on throughout).

- aggregate_age:

  Logical indicating whether to aggregate data from single-year age
  groups into custom age intervals (default is `TRUE`).

- new_age_breaks:

  Numeric vector specifying the breakpoints used to aggregate
  single-year age groups into broader age bands. Default is
  `c(0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, Inf)`.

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

- ...:

  Further arguments passed to
  [`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md),
  for example `vaccine_duration_scale`, `long_term_protection_odds`,
  `infection_immunity_years` or `burn_in_years`.

## Value

A named list containing structured parameters ready for use in the
PREVAIL dynamic transmission model.

## Details

This wrapper function loads internal datasets and processes them into
structured model input parameters for a specified country, disease, and
vaccine. It integrates demographic, vaccination, and disease data,
formatting them appropriately for use in the dynamic transmission model
within PREVAIL.

This is
[`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md)
with no custom data, so the two cannot drift apart. See that function
for the details of the historical assumptions.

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
