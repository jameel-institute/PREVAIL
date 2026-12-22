# Parent, Predecessor or Neighbour Country Used as a Proxy

Parent, Predecessor or Neighbour Country Used as a Proxy

## Usage

``` r
country_proxy(iso, proxies = PREVAIL::vaccination_country_proxies)
```

## Arguments

- iso:

  3-letter ISO country code.

- proxies:

  Table like
  [vaccination_country_proxies](https://jameel-institute.github.io/PREVAIL/reference/vaccination_country_proxies.md).

## Value

The proxy's ISO code, or `NA` if the country has none.
