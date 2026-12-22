# Write the Model Parameters as a JICVP Form Asset

Writes the scenario-independent model parameters of a history or
ensemble as the JSON file the JICVP web tool keeps beside each inputs
file (`stores/prevail/formAssets/<iso lowercase>__<disease>.json`):
natural history, the contact matrix, vaccine protection and waning,
ageing, births, deaths and migration. They are the parameters
[`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
ended the run with, so the projection continues the model that built the
state, with each year-by-year input held at its final value. The vaccine
protection and waning here must agree with the `vaccine` block of
[`write_jicvp_inputs()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_inputs.md).

## Usage

``` r
write_jicvp_form_asset(x, file = NULL, age_bands = NULL)
```

## Arguments

- x:

  A `prevail_immunity_history` or `prevail_immunity_ensemble` object.
  The first world's parameters are written. Most of them are the same in
  every world, but a fitted one is not: measles fits the first-dose take
  and the months of maternal protection, and the DTP diseases fit how
  fast vaccine and natural immunity wane. This file can hold only one
  value per model parameter, so the draws' own values are written per
  world by
  [`write_jicvp_inputs()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_inputs.md),
  in each world's `params`, and a projection has to lay those over
  these.

- file:

  Path of the JSON file to write. If `NULL` the JSON is returned as a
  string instead.

- age_bands:

  Lower bounds of wider age bands to write the parameters on, for a
  history run at single years of age; see
  [`write_jicvp_inputs()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_inputs.md),
  and
  [`collapse_jicvp_ages()`](https://jameel-institute.github.io/PREVAIL/reference/collapse_jicvp_ages.md)
  for how each parameter is collapsed. Default `NULL`, write the age
  groups the history has.

## Value

The JSON string if `file` is `NULL`, otherwise the list that was written
(invisibly).

## Details

Arrays over age group and stratum are flat with the age group varying
fastest. The case fatality arrays are those the history was run with,
which are zero (deaths from disease are not part of the history).

## See also

[`write_jicvp_inputs()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_inputs.md)
