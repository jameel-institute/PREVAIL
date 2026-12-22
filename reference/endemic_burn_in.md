# Start a Historical Run from Endemic Immunity

The historical runs start in 1950 (the first year of demographic data).
Without a burn-in everyone alive then starts susceptible, as if the
disease had never circulated, and the first years are one epidemic
through every age that overshoots the endemic state: for diphtheria in
the United Kingdom at an R0 of 4, 98% of every age group has been
infected by 1951, against 37% of under-fives and 91% of 40-44 year olds
after a burn-in. This function runs the model for `years` years before
1950 with the 1950 population, births and deaths, no migration, no
vaccination and transmission at `R0`, with one infection a day so that
the disease cannot fade out, and starts the historical run from the
result: the share of each age group that is susceptible, infected and
recovered at the end of the burn-in is applied to the 1950 population of
that age group.

## Usage

``` r
endemic_burn_in(params, R0, years = 100, seed = 1)
```

## Arguments

- params:

  Parameter list from
  [`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md).

- R0:

  Basic reproduction number during the burn-in.

- years:

  Length of the burn-in in years. Default 100, so that everyone alive in
  1950 was born during it.

- seed:

  Seed for the model's random number stream.

## Value

`params` with `S0`, `I0` (exposed and infectious) and `Rpop0` replaced
(in the unvaccinated stratum).

## Details

Nobody is vaccinated in the burn-in. Vaccination before 1950 (for
example diphtheria in the United Kingdom from 1941) is not represented;
those cohorts start with the immunity endemic transmission would have
given them.

For measles the burn-in is not needed: at an R0 of 10 or more nearly
everyone is infected as a child at endemic equilibrium, so the overshoot
of an all-susceptible start gives almost the same state (everyone past
early childhood immune) within a few years, decades before the first
serosurvey. It matters where R0 is low (diphtheria), where the overshoot
makes children in 1950 far more immune than endemic transmission would,
and where immunity wanes (pertussis), where the cohorts infected
together in the first epidemic also lose immunity together.

With annual cohort ageing (`params$input_data$annual_ageing`) the
burn-in ages cohorts once a year too, ending on the last day of its
final year, before that year's step.

Nobody leaves the unvaccinated stratum during the burn-in, so it runs
with five vaccination strata (as measles does) rather than the 7 to 13
of diphtheria and pertussis, which roughly halves its cost. (With a
single stratum the compiled model writes outside its arrays.)
