# Run an Ensemble of Histories from Posterior Draws

The same as
[`run_immunity_ensemble()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_ensemble.md),
but each world is one row of a data frame of parameter draws rather than
one cell of a grid. This is how an ensemble is built from the posterior
of a fit: every draw is run as its own world and carries the posterior
weight of that draw, so the spread across worlds is the posterior
uncertainty rather than a set of assumed values.

## Usage

``` r
run_immunity_draws(iso, disease, draws, cores = 1, ...)
```

## Arguments

- iso, disease:

  Country and disease.

- draws:

  A data frame with one row per world. Needs an `R0` column and a
  `weight` column; every other column is passed to
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
  as that world's value for the argument of the same name. An argument
  that takes more than one number, such as `measles_mcv1_efficacy`, goes
  in a list column holding one vector per world.

- cores:

  Number of worlds to run in parallel (uses
  [`parallel::mclapply()`](https://rdrr.io/r/parallel/mclapply.html);
  not available on Windows).

- ...:

  Further arguments passed to
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md),
  the same in every world.

## Value

A list of class `prevail_immunity_ensemble`, exactly as
[`run_immunity_ensemble()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_ensemble.md)
returns, so it can be written out with
[`write_immunity_json()`](https://jameel-institute.github.io/PREVAIL/reference/write_immunity_json.md).
`grid` holds the columns of `draws` together with each world's summary.

## Details

Any column of `draws` whose name is an argument of
[`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md),
or one of the model parameters it passes on (for example `mcv2_reach`,
`maternal_protection_months` or `measles_mcv1_efficacy`), is passed for
that world. Arguments that are the same in every world (`year_end`,
`transmission_history` and so on) go in `...`.

Weights are taken from the `weight` column and normalised to sum to one.
A draw may appear more than once, so an unweighted posterior sample can
be passed with `weight = 1` throughout.

## Examples

``` r
if (FALSE) { # \dontrun{
draws <- data.frame(R0 = c(12.4, 15.1, 17.8), coverage_accuracy = c(0.8, 1.1, 0.9),
                    weight = c(0.2, 0.5, 0.3))
ens <- run_immunity_draws("GBR", "measles", draws, year_end = 2025)
write_immunity_json(ens, "GBR_measles.json")
} # }
```
