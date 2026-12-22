# Summarise the Immunity of a Model State

Summarises who is susceptible and who is immune, and why, in a model
state.

## Usage

``` r
summarise_immunity(state, params, R0)
```

## Arguments

- state:

  A list of arrays `S`, `E`, `I`, `R`, `Is` and `Rc` (age by stratum by
  risk group), as returned by
  [`dust2::dust_unpack_state()`](https://mrc-ide.github.io/dust2/reference/dust_unpack.html).

- params:

  The parameter list the state was produced with (for the contact matrix
  and vaccine protection).

- R0:

  Basic reproduction number to use for the effective reproduction
  number.

## Value

A list with `reff` (see
[`effective_reproduction_number()`](https://jameel-institute.github.io/PREVAIL/reference/effective_reproduction_number.md)),
`population`, `susceptible` (effective susceptibility as a share of the
population), `vaccinated` (share in any vaccinated stratum), `infected`
(number currently infected) and `by_age`, a data frame with the shares
above for each age group.

## Details

Everyone falls into one of four groups, which sum to one within each age
group:

- `susceptible_unvaccinated`:

  Never infected and unvaccinated (or protection fully waned).

- `susceptible_vaccinated`:

  Never infected, vaccinated but not protected: the share `1 - m` of
  those in a vaccinated stratum with protection `m`.

- `immune_vaccine`:

  Never infected and protected by vaccination: the share `m` of those in
  a vaccinated stratum.

- `immune_infection`:

  Infected now or in the past (whether or not vaccinated).

`susceptible` is the sum of the first two (effective susceptibility).

Vaccine protection is also split by stratum: `immune_vaccine_short` and
`immune_vaccine_long` are the parts of `immune_vaccine` in the
short-term and long-term strata (for diphtheria, antitoxin at or above
0.1 IU/mL and basic protection; see
[`vaccine_strata_parameters()`](https://jameel-institute.github.io/PREVAIL/reference/vaccine_strata_parameters.md)),
and `vaccinated_short` and `vaccinated_long` the shares of the age group
in those strata whatever their infection history. Each of these is split
again by whether the last dose was part of the primary series (doses 1
to 3) or a booster (doses 4 to 6 for diphtheria and pertussis, see
[`dtp_booster_schedule()`](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_schedule.md)):
`vaccinated_short_primary` and `vaccinated_short_boosted` sum to
`vaccinated_short`, and `vaccinated_long_primary` and
`vaccinated_long_boosted` to `vaccinated_long`. Measles has no boosters,
so its boosted shares are 0.

By dose `d` (the last dose received): `immune_vaccine_dose<d>` is the
part of `immune_vaccine` in the strata of dose `d` (they sum to
`immune_vaccine`), and `vaccinated_short_dose<d>` and
`vaccinated_long_dose<d>` the shares in its short- and long-term strata
whatever the infection history (they sum to `vaccinated`).
`maternal_protected` is the part of `susceptible` whose susceptibility
is removed by maternal antibody (see
[`maternal_protection()`](https://jameel-institute.github.io/PREVAIL/reference/maternal_protection.md)).
