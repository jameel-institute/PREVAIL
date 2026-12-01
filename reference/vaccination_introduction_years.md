# Documented Country Vaccine Introduction Years

Years in which routine (or mass) vaccination started with the first
dose, for countries where the evidence is of high or medium confidence.
They replace the introduction year of \[vaccination_pre1980_doc\] for
those countries. Built by \`data-raw/pre1980_backfill.R\` from the
measles, diphtheria and pertussis history files.

## Usage

``` r
vaccination_introduction_years
```

## Format

A data frame with columns \`iso3\`, \`disease\`, \`introduction_year\`,
\`confidence\` (\`"high"\` or \`"medium"\`), \`source\` and \`note\`.

## Source

Sources are given by row in the \`source\` column.
