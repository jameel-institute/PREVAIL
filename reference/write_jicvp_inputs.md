# Write Present-Day Immunity as a JICVP Inputs File

Writes the result of
[`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md),
[`run_immunity_ensemble()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_ensemble.md)
or
[`run_immunity_draws()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_draws.md)
as the `version: 2` inputs file read by the JICVP web tool
(`site/inputs/<ISO>_<disease>.json`): the starting immunity of each
plausible world and the routine vaccination to carry forward. It is the
same information as
[`write_immunity_json()`](https://jameel-institute.github.io/PREVAIL/reference/write_immunity_json.md),
in the layout the tool reads. Pair it with
[`write_jicvp_form_asset()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_form_asset.md),
which writes the model parameters.

## Usage

``` r
write_jicvp_inputs(x, file = NULL, digits = 6, age_bands = NULL)
```

## Arguments

- x:

  A `prevail_immunity_history` or `prevail_immunity_ensemble` object.
  All worlds must have the same dimensions and `n_risk = 1`.

- file:

  Path of the JSON file to write. If `NULL` the JSON is returned as a
  string instead.

- digits:

  Significant digits for non-integer numbers. Default 6.

- age_bands:

  Lower bounds of wider age bands to write the state on, for a history
  run at single years of age: `c(0:4, seq(5, 80, by = 5))` gives single
  years of age under five and five-year bands above. The state is
  collapsed onto them (see
  [`collapse_jicvp_ages()`](https://jameel-institute.github.io/PREVAIL/reference/collapse_jicvp_ages.md)),
  rather than the model being run again at the coarser resolution, which
  would change the dynamics. Default `NULL`, write the age groups the
  history has. Pass the same bands to
  [`write_jicvp_form_asset()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_form_asset.md),
  so that the two files agree.

  Keep the ages under five as single years. In an age band the model
  gives a routine dose at a steady rate over the whole band (see
  [`coverage_to_daily_rate()`](https://jameel-institute.github.io/PREVAIL/reference/coverage_to_daily_rate.md)),
  so in a band of ages 0 to 4 an infant dose reaches children of every
  age under five. A single-year history gave that dose at its scheduled
  age, and holds more unvaccinated infants and fewer unvaccinated older
  children than a five-year band would settle at. A projection from such
  a state on `seq(0, 80, by = 5)` therefore starts at the right
  effective reproduction number and then drifts while routine
  vaccination works through the band: in one fitted run of measles in
  the United Kingdom from 1.07 to 0.99 in six months, against 1.07 to
  1.06 with single years under five.

## Value

The JSON string if `file` is `NULL`, otherwise the list that was written
(invisibly).

## Layout

State vectors are flat, with `k = age + n_age * stratum` (age group
fastest, 0-based), of length `n_age * n_vacc * n_risk` with
`n_risk = 1`. Stratum 0 is unvaccinated; dose `d` has a long-term
stratum `2d - 1` and a short-term stratum `2d` (in the `vaccine` block
they are numbered from 1). `S0` is the susceptible compartment
(including the vaccinated who are protected), `Rpop0` the recovered and
`I0` the exposed and infectious together, each in whole people
(integers). Their sum differs from `population` by a few people because
each is rounded on its own.

- `iso`, `disease`, `version`, `year_start`:

  Country and disease, the format version (2) and the year the state
  refers to (its first day): where a projection starts.

- `dims`, `age_breaks`:

  `n_age`, `n_vacc`, `n_risk` (always 1); lower bounds of the age groups
  separated by semicolons.

- `routine`:

  `vaccine`: the first dose, for display; `year`: the year of the latest
  reported coverage; `coverage`: that coverage by dose; `age_groups`:
  the age group (from 0) each dose is given in; `dose1_age`: that of the
  first dose; `later`: daily probabilities of vaccination for doses 2
  and later, flat over age group and stratum. They do not depend on the
  coverage accuracy in PREVAIL, which acts on the first dose only; the
  tool multiplies them by each world's `accuracy` all the same. It is
  non-zero only at the age group of dose `d` in the two strata of dose
  `d - 1`, the people who can move on to dose `d`. The first dose is
  zero here, because the tool works dose 1 out from `coverage` itself.

- `circulating`:

  `now`, `last_year`, `threshold_per_million`: whether the disease is
  taken to be circulating in the final year, the last year it was, and
  the reported-case threshold used to decide.

- `vaccine`:

  For each dose: `dose`, and for `short` and `long`: `stratum` (from 1),
  `protection` and `years` (mean time before waning, `null` if
  protection does not wane). Shown on the methods page and checked
  against the form asset. These are the first world's, and so are a
  label for the ensemble rather than a value every world shares: where
  protection or waning was fitted it differs from draw to draw, and each
  world's own values are in its `params`.

- `seed_age_weights`:

  Share of the population in each age group, used to place introduced
  infections by age.

- `worlds`:

  One entry per world, in the order of the ensemble: `R0`, `accuracy`
  (coverage accuracy, which the tool applies to the routine rates),
  `seed`, `w` (weight; sums to one), `reff`, `susc`, `vacc`,
  `population`, `infected`, `S0`, `Rpop0`, `I0` and `params`. `reff` is
  the model's effective reproduction number of this state (see
  [`effective_reproduction_number()`](https://jameel-institute.github.io/PREVAIL/reference/effective_reproduction_number.md)):
  the dominant eigenvalue of the next-generation matrix
  `R0 * e_i * C[i, j]` with
  `e_i = (1 - q_i) sum_v S[i, v] (1 - m_v)^2 / N_i`, where `m_v` is
  vaccine protection and `q_i` the maternal protection of the youngest
  age groups, `susc` the share of the population that is effectively
  susceptible, `vacc` the share in a vaccinated stratum, and `infected`
  the number currently exposed or infectious.

  `params` holds the model parameters this world was run with that
  differ from the form asset's, and is `null` when none do. A fitted
  parameter differs from draw to draw, but the form asset can hold only
  one value per model parameter, so these have to travel with the world:
  `age_vaccination_beta_modifier` (vaccine protection by age group and
  stratum, flat with the age group varying fastest), `short_term_waning`
  and `long_term_waning` (by stratum), `natural_immunity_waning`,
  `protection_weight_vacc`, `protection_weight_rec` and
  `age_maternal_protection_ends`. Which ones appear depends on the
  disease: measles fits the first-dose take and the months of maternal
  protection, the DTP diseases fit how fast vaccine and natural immunity
  wane. A projection must lay a world's `params` over the form asset
  before running it, or every draw is run with the first draw's vaccine
  and maternal parameters and the ensemble carries no parameter
  uncertainty.

The tool picks a world by its weight and, when a scenario fixes `R0` or
the coverage accuracy, only among worlds with exactly that value. An
ensemble of posterior draws, whose values are continuous, cannot be
filtered that way.

## See also

[`write_jicvp_form_asset()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_form_asset.md),
[`write_immunity_json()`](https://jameel-institute.github.io/PREVAIL/reference/write_immunity_json.md)

## Examples

``` r
if (FALSE) { # \dontrun{
ens <- run_immunity_ensemble("GBR", "measles", R0 = c(12, 15, 18),
                             coverage_accuracy = c(0.7, 1, 1.4), year_end = 2025)
write_jicvp_inputs(ens, "GBR_measles.json")
write_jicvp_form_asset(ens, "gbr__measles.json")

# a history fitted at single years of age, written on single years under five and five-year bands above
h <- run_immunity_history("GBR", "measles", R0 = 15, year_end = 2025, aggregate_age = FALSE)
bands <- c(0:4, seq(5, 80, by = 5))
write_jicvp_inputs(h, "GBR_measles.json", age_bands = bands)
write_jicvp_form_asset(h, "gbr__measles.json", age_bands = bands)
} # }
```
