# Documented Limits on a Proxy Country's Coverage

Upper limits on the coverage a country borrows from its proxy
(\[vaccination_country_proxies\]) before its own first report, where its
own coverage is documented to have been lower (see
\[borrow_proxy_coverage()\]). South Sudan takes Sudan's national
coverage before 2007, but the 2006 Southern Sudan Household Health
Survey found 43.6% DTP1, 24.0% DTP3 and 43.3% measles vaccination among
children aged 12-23 months (card or mother's report; 10.3% DTP3 by
card), against 55% DTP3 for Sudan as a whole and 80-90% in Sudan's
WUENIC series. South Sudan's first WUENIC values (2007: DTP1 35%, DTP3
25%, MCV1 36%) agree with the survey. The borrowed series is capped at
the survey values, so it follows Sudan's lower coverage of the 1980s and
holds the survey level from when Sudan's rises above it. Built by
\`data-raw/pre1980_backfill.R\` from
\`data-raw/proxy_coverage_caps.csv\`.

## Usage

``` r
vaccination_proxy_caps
```

## Format

A data frame with columns \`iso3\`, \`disease\`, \`dose_order\`,
\`coverage_percent\`, \`source\` and \`note\`.

## Source

Government of Southern Sudan Ministry of Health and Southern Sudan
Centre for Census, Statistics and Evaluation. Southern Sudan Household
Health Survey 2006 report, Table CH.1; Mbabazi et al. Pan Afr Med J
2013;16:110.
