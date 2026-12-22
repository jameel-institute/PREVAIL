# Run the Historical Period and Summarise Present-Day Immunity

Runs the model from the first year of data (1950) to the start of
`year_end` for one country and disease, under a stated assumption about
reporting, and returns the state at the end together with diagnostics
that show what the assumption implies.

## Usage

``` r
run_immunity_history(
  iso,
  disease,
  R0,
  transmission_history = c("circulating_years", "reported_cases_only",
    "transmission_only"),
  circulation_threshold = 2,
  reporting_fraction = 1,
  coverage_accuracy = 1,
  vaccine_waning = "default",
  coverage_source = c("wuenic", "median"),
  seed_floor = 10,
  year_end = "",
  seed = 1,
  keep_params = FALSE,
  snapshot_years = NULL,
  burn_in_years = "default",
  annual_ageing = NULL,
  seeding = c("hazard", "pulse"),
  rescale_population = TRUE,
  ...
)
```

## Arguments

- iso:

  A 3-letter ISO country code.

- disease:

  `"measles"`, `"diphtheria"` or `"pertussis"`.

- R0:

  Basic reproduction number while transmission is on.

- transmission_history, circulation_threshold, reporting_fraction,
  coverage_accuracy, vaccine_waning, coverage_source, seed_floor:

  The historical assumptions; see
  [`data_load_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/data_load_process_wrapper.md).

- year_end:

  The state returned is that at the start of this year. Default (`""`)
  is the current year.

- seed:

  Seed for the model's random number stream. Different seeds give
  different stochastic histories, which mainly sets where in its
  epidemic cycle a setting is at the end.

- keep_params:

  Logical; return the parameter list too? Default `FALSE`.

- snapshot_years:

  Years at whose start to record immunity by age (as in `by_age`), for
  example the years of several serosurveys, so that one run serves them
  all. Years outside the run are dropped with a warning. Default `NULL`,
  none.

- burn_in_years:

  Years of endemic transmission without vaccination run before the first
  year, so that people alive then start with the immunity endemic
  transmission gives them (see
  [`endemic_burn_in()`](https://jameel-institute.github.io/PREVAIL/reference/endemic_burn_in.md)).
  `"default"`: 100 for diphtheria and pertussis, 0 (none) for measles.

- annual_ageing:

  Logical; move everyone up one single year of age on 1 January (see
  [`age_cohorts()`](https://jameel-institute.github.io/PREVAIL/reference/age_cohorts.md))
  rather than the model's daily exponential ageing. `NULL` (default):
  `TRUE` with single years of age (`aggregate_age = FALSE`), `FALSE`
  with age groups. Snapshots and the returned state are taken at the end
  of each year, before the step, so age group `a + 1` holds those aged
  `a` in completed years on 1 January.

- seeding:

  How case-driven infections are placed under
  `transmission_history = "reported_cases_only"`, once transmission is
  switched off: `"hazard"` (default), an annual age-specific hazard that
  follows the contact matrix and spares the vaccine- and maternally
  protected, with saturated years flagged (see
  [`seed_by_hazard()`](https://jameel-institute.github.io/PREVAIL/reference/seed_by_hazard.md));
  or `"pulse"`, the model's own seeding in proportion to effective
  susceptibles at every age (as up to 0.2.0.9000).

- rescale_population:

  Logical; on 1 January of each year, rescale the susceptible and
  recovered compartments of each age group so that its total matches the
  UN WPP population by age (the mean of the 1 July values of the years
  either side), keeping the shares within the age group (see
  [`rescale_population()`](https://jameel-institute.github.io/PREVAIL/reference/rescale_population.md)).
  Default `TRUE`.

- ...:

  Further arguments passed to
  [`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md)
  (for example custom data).

## Value

A list of class `prevail_immunity_history` with:

- `iso`, `disease`, `R0`, `seed`, `year_start`, `year_end`:

  What was run. The state is at the start of `year_end`.

- `assumptions`:

  The historical assumptions used.

- `summary`:

  `reff` (the effective reproduction number at `R0`, see
  [`effective_reproduction_number()`](https://jameel-institute.github.io/PREVAIL/reference/effective_reproduction_number.md)),
  `population`, `susceptible` (effective susceptibility), `vaccinated`
  and `infected`.

- `by_age`:

  Immunity by age group and source; see
  [`summarise_immunity()`](https://jameel-institute.github.io/PREVAIL/reference/summarise_immunity.md).

- `infections`:

  By year: modelled infections (all ages and under five), reported cases
  (`NA` in years without a report), the cases used for seeding
  (`cases_used`: missing years filled in, see
  [`build_transmission_history()`](https://jameel-institute.github.io/PREVAIL/reference/build_transmission_history.md)),
  the reporting fraction this implies (reported cases over modelled
  infections), seeded infections and whether transmission was on. With
  `seeding = "hazard"`: the infections asked for in each case-driven
  year (`requested_infections`), those placed (`placed_infections`) and
  whether the year was `saturated` (every effective susceptible infected
  and still short); `NA` in other years. With
  `rescale_population = TRUE`, `population_drift`: the model's
  population at the end of the year over WPP's, before it is rescaled.

- `infections_by_age`:

  Modelled infections by year (rows, named by year) and age group
  (columns).

- `snapshots`:

  Immunity by age at the start of each of `snapshot_years`: the columns
  of `by_age` with a `year` column first, or `NULL` if none were asked
  for.

- `recent_doses`:

  By single year of age at the start of each of `snapshot_years` (or of
  `year_end` if none were asked for): the share who had a dose in the
  past 1, 2 and 5 years, and for pertussis the same for acellular and
  whole-cell doses; see
  [`recent_doses()`](https://jameel-institute.github.io/PREVAIL/reference/recent_doses.md).

- `coverage`:

  By age group and dose: the share of the age group that has had at
  least that many doses at the end of the run (`achieved`) against the
  mean reported routine coverage in the years its birth cohorts were due
  the dose (`reported`). Campaign doses, the coverage accuracy and,
  where vaccine protection wanes, waning out of a stratum all move
  `achieved` away from `reported`.

- `state`:

  `S0`, `I0` (exposed and infectious) and `Rpop0` (recovered) by age
  group, vaccination stratum and risk group, rounded to whole people,
  ready to start a projection from; and `compartments`, the six model
  compartments unrounded.

- `inputs`:

  Routine coverage and age group by dose in the final year, the final
  year's vaccination rates, protection and waning by stratum, whether
  the disease is taken to be circulating now, and the age distribution
  of the population.

- `form`:

  The model parameters a projection needs besides the state (natural
  history, demography, contact matrix, protection and waning), as they
  stand in the final year; see
  [`write_jicvp_form_asset()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_form_asset.md).

## Examples

``` r
if (FALSE) { # \dontrun{
h <- run_immunity_history("GBR", "measles", R0 = 15, year_end = 2025)
h$summary$reff
h$by_age
} # }
```
