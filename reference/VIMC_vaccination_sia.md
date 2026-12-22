# Supplementary Immunization Activities (SIA) Coverage Estimates

Campaign coverage by single year of age. Measles, diphtheria and
pertussis campaigns are built from the WHO WIISE campaign file:
cancelled and postponed activities and routine activities are dropped
(for diphtheria and pertussis also infant-only doses and under-five
vaccination weeks), doses are those reported, else coverage times
target, else coverage times the population in the target ages, and are
spread over the target ages by population. The target ages are parsed
from the age group text, with documented defaults where it cannot be
read (listed in `data-raw/sia_campaign_age_defaults.csv`). For
diphtheria and pertussis, doses are shared over the rounds recorded for
one campaign, which gives persons reached. A WIISE measles campaign is
dropped where VIMC has measles campaigns in that country-year, in which
case VIMC's are used. Rubella, MenA and polio campaigns come from the
campaign data used in Shattock et al. (2024), VIMC's measles, rubella
and MenA campaigns from the same repository, and campaigns missing from
WIISE from the literature (`data-raw/sia_campaigns_literature.csv`;
coverage is the share of each age in the band, and a literature row
replaces other sources at the same country, year and age, as for Great
Britain's 1994 school campaign, ages 5-16 at 92\\ Coverage is doses
given over the population at that age, since the model gives each
campaign as one dose to everyone reached. It is not fully vaccinated
persons (doses divided by the routine schedule), the unit of the EPI50
pipeline, with the campaigns of 2020-25 from the WHO immunization data
portal (to 2025; 2024-25 coverage over the WPP 2024 medium-variant
population). Built by `data-raw/sia_campaigns.R`.

## Usage

``` r
VIMC_vaccination_sia
```

## Format

A data frame with columns:

- area: Country

- year: Year

- age: Age

- coverage: Doses over the population at that age, capped at 0.996

- disease: Disease

- vaccine: Vaccine

- source: "wiise" (WHO campaign data), "vimc" (VIMC campaign coverage)
  or "literature"

## Source

WHO WIISE campaign data; Shattock et al., 2024, The Lancet.
https://doi.org/10.1016/S0140-6736(24)00850-X; VIMC coverage from
https://github.com/arranhamlet/epi50-vaccine-impact
