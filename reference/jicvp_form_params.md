# Model Parameters a Projection Needs besides the State

Collects, from a parameter list made by
[`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md),
the scenario-independent parameters the model needs to carry a state
forward: natural history, contact matrix, vaccine protection and waning,
ageing and demography. Anything that changes by year is taken at its
final value, because a projection from the end of the history carries
the final year forward. Arrays over age group and vaccination stratum
are flattened with the age group varying fastest.

## Usage

``` r
jicvp_form_params(params)
```

## Arguments

- params:

  Parameter list from
  [`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md).

## Value

A named list in the order of the JICVP web tool's form assets, see
[`write_jicvp_form_asset()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_form_asset.md).

## Details

Waning is written as one rate per stratum, taken from the youngest age
group. Where a pertussis history has cohorts primed with whole-cell
vaccine and a current schedule of acellular vaccine, a projection
therefore wanes the older cohorts at the acellular rate. Their
protection by age is kept.
