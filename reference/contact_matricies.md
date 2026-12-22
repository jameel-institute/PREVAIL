# Social Contact Matrices (Prem et al. 2021)

Contacts a day of a person in each five-year age band (0-4, ..., 70-74,
75+) with people in each band, all locations, by country (a list named
by ISO3 code). Countries take the matrix of Prem et al. (2021, 177
countries), else that of Prem et al. (2017), else the mean of the Prem
2021 matrices in their WHO region and income group; see
[contact_matrix_sources](https://jameel-institute.github.io/PREVAIL/reference/contact_matrix_sources.md).
Built by `data-raw/contact_matrices.R`. Expanded to single years of age
by
[`contact_matrix_single_year()`](https://jameel-institute.github.io/PREVAIL/reference/contact_matrix_single_year.md).

## Usage

``` r
contact_matricies
```

## Format

A list of 16x16 numeric matrices named by ISO3 code.

## Source

Prem K, van Zandvoort K, Klepac P, et al. (2021). PLoS Comput Biol
17(7): e1009098. https://doi.org/10.1371/journal.pcbi.1009098;
github.com/kieshaprem/synthetic-contact-matrices. Prem K, Cook AR, Jit M
(2017). PLoS Comput Biol 13(9): e1005697.
https://doi.org/10.1371/journal.pcbi.1005697
