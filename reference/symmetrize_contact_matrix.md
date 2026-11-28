# Symmetrize a Contact Matrix Using Population Weights

Computes a symmetric matrix from an asymmetric contact matrix using the
population-weighted average: \$\$C^\text{sym}\_{i,j} = (n_i C\_{i,j} +
n_j C\_{j,i}) / (n_i + n_j)\$\$

Where both age groups are empty (\\n_i + n_j = 0\\, for example ages 100
and over in a young population, or the oldest single years in a very
small one), the unweighted mean \\(C\_{i,j} + C\_{j,i}) / 2\\ is used
instead, so the matrix stays finite. Nobody is in those groups, so the
choice does not affect transmission.

## Usage

``` r
symmetrize_contact_matrix(C, pop)
```

## Arguments

- C:

  A square matrix of contact rates.

- pop:

  A numeric vector of population sizes corresponding to the rows/columns
  of \`C\`.

## Value

A symmetric square matrix of the same dimensions as \`C\`.
