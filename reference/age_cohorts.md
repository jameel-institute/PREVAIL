# Age the Model's Cohorts by One Year

Applies \[shift_cohort_array()\] to the six compartments of a running
model.

## Usage

``` r
age_cohorts(sys, index)
```

## Arguments

- sys:

  A dust2 system of \[transmission_model()\] with one particle.

- index:

  Its state index (\`dust2::dust_unpack_index()\`).

## Value

\`NULL\`, invisibly; the system's state is changed.
