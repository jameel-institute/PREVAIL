# Borrow a Proxy Country's Coverage Before a Country's First Report

Successor states and territories have no data for the years before their
first report (Montenegro to 2005, South Sudan to 2006, Timor-Leste to
2001, Kosovo to 2019; several territories to 2017), when their children
were vaccinated by the predecessor or parent state's programme. For each
primary dose, the years before the country's own first report of that
dose take the proxy's reported coverage (see
[vaccination_country_proxies](https://jameel-institute.github.io/PREVAIL/reference/vaccination_country_proxies.md)).
Where the country's own coverage is documented to have been lower than
the proxy's
([vaccination_proxy_caps](https://jameel-institute.github.io/PREVAIL/reference/vaccination_proxy_caps.md):
South Sudan, whose 2006 household survey found DTP3 24\\ documented
value. The pre-1980 back-fill then applies as for any country.

## Usage

``` r
borrow_proxy_coverage(routine, proxy_routine, cap = NULL)
```

## Arguments

- routine:

  Processed routine coverage of the country (percent).

- proxy_routine:

  Processed routine coverage of the proxy country.

- cap:

  Upper limit (percent) on the borrowed coverage, named by dose order,
  or `NULL` for none.

## Value

`routine` with the proxy's rows added before each dose's first report.
