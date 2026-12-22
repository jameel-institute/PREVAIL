# Seed a Running Model by the Age-Specific Hazard

Reads the state of a running model, places `requested` infections with
[`seed_by_hazard()`](https://jameel-institute.github.io/PREVAIL/reference/seed_by_hazard.md)
and moves them from the susceptible to the exposed compartment.

## Usage

``` r
seed_model_by_hazard(sys, index, params, requested)
```

## Arguments

- sys:

  A dust2 system of `transmission_model()` with one particle.

- index:

  Its state index
  ([`dust2::dust_unpack_index()`](https://mrc-ide.github.io/dust2/reference/dust_unpack.html)).

- params:

  The parameter list it runs with.

- requested:

  Number of infections to place.

## Value

The result of
[`seed_by_hazard()`](https://jameel-institute.github.io/PREVAIL/reference/seed_by_hazard.md).
