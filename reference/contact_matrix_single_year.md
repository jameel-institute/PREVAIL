# Contact Matrix by Single Year of Age

Expands a contact matrix in five-year bands (Prem et al.: the mean
number of contacts a day a person in band `I` makes with people in band
`J`, bands 0-4 to 75-79) to single years of age, for the model's force
of infection \\\lambda_i = \beta \sum_j C\_{ij} I_j / N_j\\.

## Usage

``` r
contact_matrix_single_year(M, pop, band_width = 5)
```

## Arguments

- M:

  Square matrix of contacts by band.

- pop:

  Population by single year of age (0 upwards), used for the split
  within bands and for reciprocity.

- band_width:

  Width of the bands in years. Default 5.

## Value

A square matrix with one row and column per element of `pop`.

## Details

Age `a` takes band \\\lfloor a / 5 \rfloor\\, and every age from 75 the
last band. (Up to 0.2.0.9000 each age took the band whose label was
nearest, so ages 0 to 7 took the 0-4 band.) Contacts of someone aged `i`
with band `J` are shared among its single years in proportion to their
population, so \\C\_{ij} = M\_{IJ} N_j / N_J\\. Reciprocity is imposed
on the band totals, \\N_I M\_{IJ} = N_J M\_{JI}\\ (the mean of the two
directions), which gives \\N_i C\_{ij} = N_j C\_{ji}\\ at single years.
The matrix is then divided by its dominant eigenvalue, so that the
next-generation matrix of a fully susceptible population, \\\beta D
C\_{ij} N_i / N_j\\, has dominant eigenvalue \\\beta D\\: with \\\beta =
R_0 / D\\ the model reproduces `R0` (see
[`effective_reproduction_number()`](https://jameel-institute.github.io/PREVAIL/reference/effective_reproduction_number.md)).
Up to 0.2.0.9000 the matrix was forced to be symmetric and doubly
stochastic, which removes the differences in how many contacts each age
makes.
