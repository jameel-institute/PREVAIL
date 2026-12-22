# WHO Region and Income Group of a Country

The WHO region from
[`get_WHO_region()`](https://jameel-institute.github.io/PREVAIL/reference/get_WHO_region.md)
and the World Bank income group from
[`get_income_group()`](https://jameel-institute.github.io/PREVAIL/reference/get_income_group.md).
A country with neither (territories, and the Cook Islands and Niue,
which the World Bank does not classify) takes the missing one from its
parent, predecessor or neighbour in
[vaccination_country_proxies](https://jameel-institute.github.io/PREVAIL/reference/vaccination_country_proxies.md).

## Usage

``` r
country_region_income(iso, proxies = PREVAIL::vaccination_country_proxies)
```

## Arguments

- iso:

  3-letter ISO country code.

- proxies:

  Table like
  [vaccination_country_proxies](https://jameel-institute.github.io/PREVAIL/reference/vaccination_country_proxies.md).

## Value

A list with `region` (for example `"EUR"`) and `income` (`"HIC"`,
`"UMIC"`, `"LMIC"` or `"LIC"`), either `NA` if neither the country nor
its proxy has one.
