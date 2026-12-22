# Age the Model's Cohorts by One Year

Applies
[`shift_cohort_array()`](https://jameel-institute.github.io/PREVAIL/reference/shift_cohort_array.md)
to the six compartments of a running model.

## Usage

``` r
age_cohorts(sys, index)
```

## Arguments

- sys:

  A dust2 system of `transmission_model()` with one particle.

- index:

  Its state index
  ([`dust2::dust_unpack_index()`](https://mrc-ide.github.io/dust2/reference/dust_unpack.html)).

## Value

`NULL`, invisibly; the system's state is changed.
