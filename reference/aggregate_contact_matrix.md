# aggregate_contact_matrix

Aggregate and Rescale a Square Contact Matrix

## Usage

``` r
aggregate_contact_matrix(mat, age_breaks, population, symmetric = TRUE)
```

## Arguments

- mat:

  A square numeric matrix of contacts (e.g., 101 x 101 for ages 0-100).

- age_breaks:

  Numeric vector of lower age boundaries for groups (e.g.,
  `c(0, 5, 10, ..., Inf)`).

- population:

  A data frame with columns `time`, `age` (integer, 1-based), and
  `value` (population count).

- symmetric:

  Logical; if `TRUE`, enforces reciprocity between age groups (default:
  `TRUE`).

## Value

A square numeric matrix of dimension `length(age_breaks) - 1`.

## Details

Aggregates a square contact matrix (contacts a day of a person in row
group with people of each column group) to custom age groups: each
group's contacts are the population-weighted mean over its rows, summed
over the columns of the other group.

The population weights are the mean population of each single year of
age over time. With `symmetric = TRUE` the contacts are made reciprocal,
\\N_G C\_{GH} = N_H C\_{HG}\\, and the matrix is scaled to a dominant
eigenvalue of 1, so that the model's \\\beta = R_0 / D\\ reproduces `R0`
(see
[`contact_matrix_single_year()`](https://jameel-institute.github.io/PREVAIL/reference/contact_matrix_single_year.md)).
Up to 0.2.0.9000 the result was made doubly stochastic instead.
