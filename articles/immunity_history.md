# Immunity histories and ensembles

## What an immunity history is

A projection needs a starting point: who in the population is
susceptible, who is protected by vaccine and who by past infection,
today.
[`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
builds that starting point by running the model forward through a
country’s own vaccination and case history (reported routine coverage,
campaigns, cases and the population from the UN World Population
Prospects), after a burn-in that brings the disease to equilibrium
first. What it returns is the state of the population at the end of the
history, and summaries of it.

This article runs one history, reads what comes back, runs a small
ensemble of histories from parameter draws, and writes the file the
JICVP web tool reads. The histories here stop at 2000 so that the
article builds in seconds; use the default (the latest year with data)
for real work.

## One history

We run measles in Palestine with a basic reproduction number `R0` of 15.
`seed` sets the stochastic seeding of infections, so the same call gives
the same history.

``` r

h <- run_immunity_history("PSE", "measles", R0 = 15, year_end = 2000, seed = 1)
class(h)
#> [1] "prevail_immunity_history"
```

### The reproduction number

`h$summary` holds the headline numbers for the end of the history.
`reff` is the effective reproduction number: the dominant eigenvalue of
the next-generation matrix implied by who is still susceptible (see
[`effective_reproduction_number()`](https://jameel-institute.github.io/PREVAIL/reference/effective_reproduction_number.md)).
Where measles is endemic it sits close to 1; above 1 means an outbreak
can grow.

``` r

h$summary$reff
#> [1] 0.9980169
h$summary[c("population", "susceptible", "vaccinated", "infected")]
#> $population
#> [1] 3104022
#> 
#> $susceptible
#> [1] 0.08463246
#> 
#> $vaccinated
#> [1] 0.5225932
#> 
#> $infected
#> [1] 92
```

`susceptible` and `vaccinated` are shares of the population. `infected`
is a number of people.

### Immunity by age

`h$by_age` has one row per age group. Everyone is in exactly one of four
groups, which sum to one within each age group: never infected and
unvaccinated (`susceptible_unvaccinated`), never infected and vaccinated
but not protected (`susceptible_vaccinated`), never infected and
protected by vaccine (`immune_vaccine`), and infected now or in the past
(`immune_infection`).

``` r

cols <- c("age", "susceptible_unvaccinated", "susceptible_vaccinated", "immune_vaccine", "immune_infection")
head(h$by_age[cols], 8)
#>     age susceptible_unvaccinated susceptible_vaccinated immune_vaccine
#> 1   0–4               0.08724442            0.060169294     0.79939205
#> 2   5–9               0.08004325            0.050665135     0.67312251
#> 3 10–14               0.07804160            0.037093449     0.49281297
#> 4 15–19               0.06782913            0.024057032     0.31961486
#> 5 20–24               0.05083570            0.014130216     0.18773001
#> 6 25–29               0.03406364            0.007870749     0.10456852
#> 7 30–34               0.02072930            0.004245434     0.05640362
#> 8 35–39               0.01192034            0.002153607     0.02861220
#>   immune_infection
#> 1       0.05319424
#> 2       0.19616910
#> 3       0.39205199
#> 4       0.58849898
#> 5       0.74730408
#> 6       0.85349709
#> 7       0.91862165
#> 8       0.95731385

# the four groups sum to one in every age group
range(rowSums(h$by_age[cols[-1]]))
#> [1] 1 1
```

## An ensemble from parameter draws

One history is one guess at the parameters. A fit of the model to
serosurveys gives a posterior, a set of parameter draws each with a
weight, and
[`run_immunity_draws()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_draws.md)
runs every draw as its own world. `draws` needs an `R0` column and a
`weight` column; any other column is passed to
[`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
for that world.

``` r

draws <- data.frame(
  R0 = c(12, 18),
  coverage_accuracy = c(1, 0.8),
  weight = c(1, 3)
)
ens <- run_immunity_draws("PSE", "measles", draws, year_end = 2000)
```

The weights are scaled to sum to one. `ens$grid` has the draws next to
each world’s headline summary.

``` r

ens$grid
#>   R0 coverage_accuracy weight      reff susceptible vaccinated population
#> 1 12               1.0   0.25 0.9560973  0.09491037  0.5224553    3104022
#> 2 18               0.8   0.75 1.0273736  0.07936564  0.5151602    3104022
#>   infected
#> 1       37
#> 2      605
```

The weighted mean of `reff` across worlds is the ensemble’s reproduction
number, and its spread across worlds, weighted by `weight`, is the
uncertainty in it.

``` r

with(ens$grid, sum(weight * reff))
#> [1] 1.009555
```

## Writing the inputs for the JICVP tool

[`write_jicvp_inputs()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_inputs.md)
writes the ensemble as the inputs file the JICVP web tool reads: the
final state of each world and its weight, and the routine vaccination
rates to carry forward.
[`write_jicvp_form_asset()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_form_asset.md)
writes the file of scenario-independent model parameters that goes
beside it. With no `file` they return the JSON as a string.

``` r

inputs_file <- tempfile(fileext = ".json")
write_jicvp_inputs(ens, inputs_file)

inputs <- jsonlite::fromJSON(inputs_file, simplifyVector = FALSE)
names(inputs)
#>  [1] "iso"              "disease"          "version"          "year_start"      
#>  [5] "dims"             "age_breaks"       "routine"          "circulating"     
#>  [9] "vaccine"          "seed_age_weights" "worlds"
length(inputs$worlds)
#> [1] 2
```

A history run at single years of age (`aggregate_age = FALSE`) is
written on wider age bands by passing `age_bands` to both functions. Use
`age_bands = c(0:4, seq(5, 80, by = 5))`, which keeps single years of
age under five: in a band of ages 0 to 4 the model gives an infant dose
to children of every age under five, so a projection from a single-year
state on plain five-year bands drifts while routine vaccination works
through that band.
