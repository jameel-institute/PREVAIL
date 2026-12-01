# Year of the Switch to Acellular Pertussis Vaccine

The first year acellular pertussis vaccine was used for the infant
series, by country, used to split recent pertussis doses into whole-cell
and acellular (see \[recent_doses()\]). Countries without a row keep the
vaccine type of their latest WHO schedule in every year. Built by
\`data-raw/pertussis_ap_history.R\` from the pertussis vaccination
history notes; low-confidence years (Greece, Croatia) are left out.

## Usage

``` r
pertussis_ap_history
```

## Format

A data frame with columns \`iso3\`, \`ap_from\`, \`confidence\` and
\`source\`.

## Source

Sources are given by row in the \`source\` column.
