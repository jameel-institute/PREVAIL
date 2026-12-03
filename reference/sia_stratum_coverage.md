# Campaign Coverage of Vaccinated and Unvaccinated Children

Campaign (SIA) coverage is doses over the target population. Given to
every vaccination stratum alike, repeated campaigns took cohorts with
20-50% routine coverage to 95% or more ever vaccinated. The default rule
(\`rule = "dynamice"\`) is that of DynaMICE, the LSHTM measles model of
the Vaccine Impact Modelling Consortium (Auzenbergs et al. Lancet Glob
Health 2023;11:e1194-204, Methods; code \`SIAcov\` in
github.com/lshtm-vimc/dynamice,
\`vaccine2019_sia_adjBeta_mcv2_siaNever.F95\`):

## Usage

``` r
sia_stratum_coverage(
  sia,
  rule = c("dynamice", "capped"),
  never_reached = 0.077,
  zero_dose_reach = 0.65,
  max_coverage = 0.9,
  routine_first = NULL,
  first_dose_age = 0.75,
  routine_second = NULL,
  second_dose_age = NULL,
  mcv2_reach = 0
)
```

## Arguments

- sia:

  Data frame of campaign coverage with columns \`year\`, \`age\` (single
  years) and \`coverage\` (proportion), or \`NULL\`.

- rule:

  \`"dynamice"\` (default) or \`"capped"\`.

- never_reached:

  Share of each cohort reached by campaigns only after everyone else
  (\`rule = "dynamice"\`): one number, or one per birth year named by
  year (see \[never_reached_by_cohort()\]).

- zero_dose_reach:

  Reach of children with no dose relative to vaccinated children (\`rule
  = "capped"\`). \`NA\` gives every stratum the capped coverage.

- max_coverage:

  Cap on campaign coverage (\`rule = "capped"\`).

- routine_first:

  Coverage (proportion) of routine dose 1 by year, named by year, or
  \`NULL\` (no routine dose).

- first_dose_age:

  Age (years) of routine dose 1: one value, or one per year named by
  year.

- routine_second, second_dose_age, mcv2_reach:

  Measles dose 2 reaching children without dose 1 (see
  \[mcv2_reach_split()\]): coverage of routine dose 2 by year and its
  age, like \`routine_first\` and \`first_dose_age\`, and the reach
  \`u\`. From the year of age that contains \`second_dose_age\`, the
  share without a routine dose is \`1 - c1 - catchup\` rather than \`1 -
  c1\`. Default \`mcv2_reach = 0\`, unused.

## Value

\`sia\` with one row per year and age, \`coverage\` (after the cap of
the rule), \`coverage_vaccinated\`, the share of the vaccinated strata
each campaign vaccinates, and \`coverage_zero_dose\`, the share of the
unvaccinated stratum.

## Details

\* Campaign doses are distributed at random among the target population,
except for a share \`never_reached\` (7.7%, the mean share of
1-year-olds in 92 low- and middle-income countries in 2010-19 who had
none of DTP, BCG, measles or polio vaccine; Cata-Preta et al. Vaccine
2021;39:4564-70) who are reached only once everybody else has had a
campaign dose. With \`z\` the share of the cohort with no dose and \`h =
never_reached\`, the reachable children all have coverage \`c / (1 -
h)\`: the unvaccinated stratum takes \`c / (1 - h) \* (z - h) / z\` and
the vaccinated strata \`c / (1 - h)\`. If \`z \<= h\`, every dose goes
to the vaccinated strata (\`c / (1 - z)\`), and the unvaccinated stratum
takes none. Both are capped at 1. A campaign with more doses than
reachable children (\`c \> 1 - h\` where all are unvaccinated) also
reaches the never-reached group. \* Coverage above 1 (more doses than
the target population) is set to 0.95, as DynaMICE does; lower coverage
is used as reported. The packaged campaign coverage
(\[VIMC_vaccination_sia\]) is capped at EPI50's 0.996, so 0.996 and
above count as above 1.

DynaMICE applies the rule to the unvaccinated people in the whole target
age range at the time of the campaign. The coverage here is fixed before
the model is run, so \`z\` is worked out for each single-year birth
cohort: the share without routine dose 1 (\`routine_first\`, counted
from the year of age that contains \`first_dose_age\`, in which the
model gives it to the cohort's unvaccinated) times the share missed by
the cohort's earlier campaigns. Repeated campaigns therefore drive each
cohort's unvaccinated share down to \`never_reached\`, and no further
(unless a campaign has more doses than reachable children). The fixed
never-reached group agrees with Lessler et al. (PLoS Med
2011;8:e1001110), who estimated that 7% (Ghana), 23% (Madagascar) and
31% (Sierra Leone) of children were never accessible to routine or
campaign vaccination.

\`rule = "capped"\` keeps the rule of the previous version, for
sensitivity: coverage is capped at \`max_coverage\` (0.9; post-campaign
surveys find lower coverage than the administrative figures in 20 of 22
measles campaigns of 2019-24, Danovaro-Holliday et al. Vaccines
2024;12:1257), children with no dose are reached at \`zero_dose_reach\`
(0.65) times the coverage of vaccinated children (Portnoy et al. Vaccine
2018;36:170-8: a mean 66% of zero-dose children reached in 14
countries), and later campaigns reach the same zero-dose children as
earlier ones. With \`zero_dose_reach = NA\` and \`max_coverage = 0.996\`
it gives every stratum the same coverage, as up to 0.2.0.9000.
