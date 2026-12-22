# Collapse a History or Ensemble onto Wider Age Bands

Rewrites every world of an ensemble at a coarser age resolution, so that
a state fitted at single years of age can be written out on the age
bands the JICVP web tool expects without running the model again at the
coarser resolution (which would change the dynamics, and so the immunity
the tool shows). Only what
[`write_jicvp_inputs()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_inputs.md)
and
[`write_jicvp_form_asset()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_form_asset.md)
read is collapsed: the dimensions and age breaks, the state and its
compartments, the routine vaccination inputs and the model parameters in
`form`. The diagnostics a world carries for its own sake (`summary`,
`by_age`, `coverage`, the infection series) are left at the resolution
they were produced at.

## Usage

``` r
collapse_jicvp_ages(x, lower)
```

## Arguments

- x:

  A `prevail_immunity_ensemble` (see
  [`as_immunity_ensemble()`](https://jameel-institute.github.io/PREVAIL/reference/as_immunity_ensemble.md)).

- lower:

  Lower bounds of the target age bands.

## Value

The ensemble, with every world collapsed onto the bands.

## Details

Each quantity is collapsed by what it means in the model:

- Counts:

  The compartments, the state, migration numbers and the age
  distribution are numbers of people (or shares of them), so they add up
  within a band.

- Contacts:

  `contact_matrix[i, j]` is the contacts a day one person of age `i`
  makes with people of age `j` (the model's `lambda_contact`). Contacts
  with a band are all of its ages' contacts together, so the columns add
  up; the contacts of a band are those of an average person in it, so
  the rows take a population-weighted mean. The result is scaled back to
  a dominant eigenvalue of one, the convention that makes the model's
  \\\beta = R_0 / D\\ reproduce `R0` (see
  [`normalise_contact_matrix()`](https://jameel-institute.github.io/PREVAIL/reference/normalise_contact_matrix.md)).

- Rates and shares:

  Vaccine protection, case fatality, severity, complications, deaths and
  births are per person, so they take a mean weighted by the people they
  apply to: by age group and stratum where they differ by stratum, by
  the reproductive population for births, and by the age group's
  population otherwise.

- Vaccination rates:

  A daily probability of vaccination competes with ageing out of the age
  group, so what it is worth is the share vaccinated while passing
  through it. Those shares combine over the age groups of a band and the
  total goes back to a daily rate at the band's own, slower ageing (see
  [`coverage_to_daily_rate()`](https://jameel-institute.github.io/PREVAIL/reference/coverage_to_daily_rate.md)),
  which keeps the coverage each dose achieves.

- Ageing:

  People leave a band after its width in years, not after one year, so
  the ageing rate is the reciprocal of the band width (see
  [`model_aging_rate()`](https://jameel-institute.github.io/PREVAIL/reference/model_aging_rate.md)).

- Age indices:

  The reproductive age bounds, the age at which maternal protection ends
  and the age group each dose is given in point at an age group, so they
  move to the band that contains it.

- Maternal protection:

  A band is wider than an age group, so the model then protects the
  whole of the band the last protected age group falls in, and that band
  holds more susceptible people than the age groups that were protected.
  The two maternal protection weights are therefore multiplied by the
  share of the band's effective susceptibles who were in a protected age
  group. The band then loses the same susceptibility as the age groups
  did, and the effective reproduction number of the collapsed state is
  that of the run. The share is that of the collapsed state: it is not
  updated as a projection changes who in the band is susceptible.
