# Disease Natural History Parameters

Epidemiological parameters such as R0, incubation period, infectious
period, and duration of immunity for key diseases.

## Usage

``` r
disease_parameters
```

## Format

A data frame with columns:

- disease: Disease name

- parameter: Parameter name

- value: Value of parameter

- unit: Unit

- comment: Notes or source details

## Source

Literature estimates from peer-reviewed sources

## Details

A `natural immunity waning period` of 0 means lifelong infection
immunity: measles, and diphtheria (set by
`data-raw/immunity_parameters.R`; Galazka 2000, Swart et al. 2016).
Pertussis infection immunity lasts 10 years.
