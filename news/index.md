# Changelog

## PREVAIL 0.6.7

- [`write_jicvp_inputs()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_inputs.md):
  each world’s `reff` is now the model’s own effective reproduction
  number of that state, maternal protection of infants included, so it
  equals the `summary$reff` of the run it came from (it used to leave
  maternal protection out, and was about 9% higher for measles in the
  United Kingdom).
- Collapsing a single-year state onto wider age bands (`age_bands`) now
  scales the two maternal protection weights by the share of the
  protected band’s effective susceptibles who were in a protected age
  group. The model protects the whole of that band, which holds more
  susceptible people than the infants who were protected, so the weights
  as they were removed too much susceptibility (up to 12% of the
  effective reproduction number). With the scaling the collapsed state
  has the run’s effective reproduction number to within 0.5% in nine of
  ten country and disease settings and within 1.6% in 99 of 100 (the
  largest gap is 3.8%, in a territory of 83,000 people). What is left is
  the merging of ages itself: it is the same size with maternal
  protection switched off. The model and the histories are unchanged.
- The help for `age_bands` now says to keep single years of age under
  five, `c(0:4, seq(5, 80, by = 5))`. In a band of ages 0 to 4 the model
  gives a routine infant dose at a steady rate to children of every age
  under five, so a projection from a single-year state on plain
  five-year bands starts at the right effective reproduction number and
  then drifts as routine vaccination works through the band (one fitted
  run of measles in the United Kingdom: 1.07 to 0.99 in six months,
  against 1.07 to 1.06 with single years under five). With single years
  under five the maternal protection weights need no scaling, and the
  collapsed state has the run’s effective reproduction number more
  closely.

## PREVAIL 0.6.6

- Package housekeeping, with no change to the model or to any output.
  `roxygen2::roxygenise()` no longer drops `useDynLib(PREVAIL)` from
  `NAMESPACE`: the tag now lives in `R/PREVAIL-package.R`. Help pages
  are built with markdown on, so backticks and `[links()]` in them
  render as code and links, and the broken links to
  `transmission_model()` are fixed.
- New tests for
  [`run_immunity_draws()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_draws.md),
  [`summarise_immunity()`](https://jameel-institute.github.io/PREVAIL/reference/summarise_immunity.md)
  and
  [`effective_reproduction_number()`](https://jameel-institute.github.io/PREVAIL/reference/effective_reproduction_number.md)
  (rebuilt by hand from the next-generation matrix with protection
  squared and maternal protection applied once), and for the small
  helpers that need no model run.
- New vignette on the immunity-history workflow, a function index for
  the pkgdown site, an updated README and an `R-CMD-check` workflow.

## PREVAIL 0.6.5

- [`write_jicvp_inputs()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_inputs.md)
  writes, for each world, the model parameters that draw was run with
  where they differ from the form asset’s, as `params`. A form asset
  holds one value per model parameter, so until now every draw of an
  ensemble was handed to the tool with the first draw’s vaccine and
  maternal parameters, whatever its own were. Those parameters are
  fitted, so they differ from draw to draw: measles fits the first-dose
  take and the months of maternal protection, the DTP diseases fit how
  fast vaccine and natural immunity wane. A projection that ignored this
  ran every draw with one draw’s parameters, so its ensemble carried no
  parameter uncertainty at all and was centred wherever that draw
  happened to sit. A world whose parameters match the form asset writes
  nothing, so a disease whose protection is not fitted costs no extra
  size.

- [`summarise_immunity()`](https://jameel-institute.github.io/PREVAIL/reference/summarise_immunity.md)
  adds `susceptible_effective_sq` to `by_age`: the susceptible share of
  each age group with the vaccine protection term squared. The model
  applies the vaccination modifier twice in a transmission cycle, once
  to how infectious a vaccinated person is and once to how readily they
  are infected, so this, and not the plain susceptible share, is what
  the next-generation matrix carries. Storing it by age means an
  effective reproduction number consistent with the model can be rebuilt
  from a saved summary, without the state by vaccination stratum that a
  finished run throws away.

## PREVAIL 0.6.4

- [`write_jicvp_inputs()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_inputs.md)
  and
  [`write_jicvp_form_asset()`](https://jameel-institute.github.io/PREVAIL/reference/write_jicvp_form_asset.md)
  take `age_bands`, the lower bounds of wider age bands to write on:
  `seq(0, 80, by = 5)` gives the 17 bands the JICVP web tool’s labels,
  charts and under-five and under-fifteen definitions assume. A state
  fitted at single years of age is collapsed onto them at export rather
  than the model being run again in bands, which would change the
  dynamics and so the immunity the tool shows. Each quantity is
  collapsed by what it means in the model: counts add up, contacts sum
  over the columns and take a population-weighted mean down the rows,
  per-person rates and shares are averaged over the people they apply
  to, vaccination rates keep the coverage each dose achieves, the ageing
  rate becomes the reciprocal of the band width, and age indices move to
  the band that holds them.

## PREVAIL 0.6.3

- [`run_immunity_draws()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_draws.md)
  takes list columns in `draws`, one vector per world, so a world can
  set a parameter that is more than one number, such as
  `measles_mcv1_efficacy`.

## PREVAIL 0.6.2

- Greece has a documented second-dose measles (MCV2) introduction year,
  1991 (Georgakopoulou et al. 2018), so its MCV2 rises linearly over
  five years to the first WUENIC value instead of starting at 0 until
  2007 (`data-raw/mcv2_introduction_years.csv`).

## PREVAIL 0.6.1

- `measles_mcv1_efficacy` is recorded in `input_data` as two numbers,
  `mcv1_efficacy_9_11m` and `mcv1_efficacy_12m`. In 0.6.0 it was one
  field of length two, which made `input_data` two rows long and stopped
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
  with “the condition has length \> 1”.

## PREVAIL 0.6.0

- New arguments `maternal_protection_months` (any disease, in place of
  the table’s “age maternal protection ends”) and
  `measles_mcv1_efficacy` (protection from a first measles dose at 9-11
  months and at 12+ months, in place of 0.85 and 0.93), so that fits can
  vary the two terms that Fu et al. (2026) fitted to measles serosurveys
  with DynaMICE. Both are passed on by
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
  and recorded in `input_data`.

## PREVAIL 0.5.0

- New `transmission_history = "transmission_only"`: infections come from
  the model alone. Transmission is on at `R0` in every year and only
  `seed_floor` importations are seeded on 1 January each year; reported
  cases are not seeded and `reporting_fraction` is not used. The
  reporting fraction a run implies is in `$infections$implied_reporting`
  (reported cases over modelled infections), so it becomes an output
  rather than an input.

## PREVAIL 0.4.1

- Catch-up first doses when MMR started, as measles campaign rows from
  the literature: the school-age dose reached older cohorts who never
  had a toddler MMR dose. Finland at 6 years in 1982-86 (cohorts
  1976-80, 85%), Sweden at 12 in 1986-92 (cohorts 1974-80, 88%,
  continuing the 1982-85 rows) and Norway at 12 in 1983-93 (cohorts
  1971-81, 90%), all low confidence. Each ends with the cohort before
  the first one the pre-report MCV2 rows reach, so no cohort gets the
  school dose twice. Denmark needs none: its 1987 single-dose offer to
  the 1974-86 cohorts is already in.

## PREVAIL 0.4.0

- New measles argument `mcv2_reach`
  ([`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md),
  passed on by
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)),
  between 0 and 1: how far the second routine dose reaches children who
  missed the first. MCV2 went only to MCV1 recipients, so the share
  `1 - c1` of each cohort never had a routine dose, while fits put
  high-income cohorts of the 1980s and 90s at 91-98% seropositive.
  Children without MCV1 now get MCV2 with probability `u * c2` and MCV1
  recipients with `(c2 - (1 - c1) * u * c2) / c1`, so MCV2 coverage
  stays `c2`
  ([`mcv2_reach_split()`](https://jameel-institute.github.io/PREVAIL/reference/mcv2_reach_split.md)).
  A child with MCV2 but not MCV1 has one dose, given at the MCV2 age out
  of the unvaccinated stratum, with dose-1 protection. The default 0
  keeps the nested doses and leaves every output unchanged; 1 makes the
  doses independent. Campaigns see the catch-up as a routine dose from
  the MCV2 age.
- Measles campaigns from the literature
  (`data-raw/sia_campaigns_literature.csv`, added to
  `VIMC_vaccination_sia`): Great Britain’s November 1994 school
  measles-rubella campaign reached ages 5-16 at 92% (Hansard), replacing
  WIISE’s ages 5-14 at 87%; Denmark’s 1987 MMR offer to children born
  1974-86 (ages 2-13, 24-79% by age band); the Netherlands 1987-89 (age
  4, 85%, low confidence); Sweden 1982-85 (age 12, 88%); Canada 1996
  (ages 5-17, 72%, low); Singapore 1997 (ages 12-18, 82%); Japan 2008-12
  (ages 12 and 17, 88% and 81%); Turkey 2003 (ages 6-14, 97%) and 2004
  (ages 1-5, 90%, low). Coverage is the share of each age in the band.
  `data-raw/sia_campaigns.R` now keeps literature rows of any confidence
  that have a coverage, and a literature row replaces other sources at
  the same country, year and age (it was not rerun: that would change
  Qatar 2024).
- MCV2 before its first WUENIC report: Finland (1987-2015, 85-95%),
  Sweden (88-93%), Norway (90%), Denmark (85%) and Great Britain
  (1996-99, 10-70%) take documented or proposed coverage
  (`vaccination_overrides`, `data-raw/measles_overrides_2026.csv`)
  instead of the 5-year ramp from introduction, mostly low confidence.
  Rows are moved from the year the dose was given to the year the same
  birth cohort reaches PREVAIL’s MCV2 age (Sweden’s 12-year dose of 1993
  went to the 1981 cohort, which reaches PREVAIL’s age 7 in 1988; Norway
  13 to 11, Denmark 12 to 4), and the school-age dose is 0 until the
  first toddler cohorts reach it. Other countries keep the ramp.
- German MCV1 in 1980-90 is 0.20 x 0.95 + 0.80 x WUENIC (39-79% against
  WUENIC’s 25-75%): WUENIC appears to cover West Germany only, and
  vaccination was compulsory in the East. Low confidence.

## PREVAIL 0.3.2

- China’s national measles campaign of September 2010 reached about 103
  million children aged 8 months to 14 years (the upper age varied by
  province). `VIMC_vaccination_sia` held only ages 0-4, capped at 0.996,
  so the doses beyond them are added for ages 5-14 at coverage 0.11
  (`data-raw/sia_campaigns_literature.csv`). No other rows change.

## PREVAIL 0.3.1

- [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
  rescales the population to UN WPP by age each 1 January
  (`rescale_population = TRUE`, the default, single years of age or age
  groups), keeping the shares within each age group, so immunity shares
  are unchanged. Deaths, births and net migration are applied as rates
  to the model’s own population, and by 2023 it had drifted from WPP:
  with single years of age India +26%, Nigeria +17%, Ireland +17%,
  Germany -5%; with five-year groups India +5%, Ireland +11%, Germany
  -8%, Niue nine times WPP. The yearly correction is now a median 0.1%
  (`infections$population_drift` records it).
- With annual ageing each age group from 1 takes the mean of the death
  rates of its age and the age below: it holds people half a year
  younger than its WPP age through the year, so age group 1 had taken
  the age-1 death rate for infants in the second half of their first
  year.

## PREVAIL 0.2.0.9000

Additions for fitting diphtheria and pertussis serosurveys.

- [`summarise_immunity()`](https://jameel-institute.github.io/PREVAIL/reference/summarise_immunity.md)
  (and so `by_age` and `snapshots` of
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md))
  splits `vaccinated_short` and `vaccinated_long` by whether the last
  dose was primary (doses 1 to 3) or a booster (doses 4 to 6):
  `vaccinated_short_primary`, `vaccinated_short_boosted`,
  `vaccinated_long_primary` and `vaccinated_long_boosted`. Diphtheria
  surveys at 0.01 IU/mL put children with only the primary series well
  below the share ever vaccinated, so fitting them needs the long-term
  stratum split by boosting.

- `WHO_vaccination_routine` is updated to the WUENIC 2025 revision (WHO
  and UNICEF, released 15 July 2026), which reports coverage for
  1980-2025 (the packaged data ended in 2023, with 2024 and later
  carried forward). 222 countries and territories gain 2024 and 2025
  WUENIC; administrative and official figures now run to 2025. Only the
  last WUENIC year is carried forward from 2026. The revision also
  revises earlier years (by more than 5 points in Tajikistan,
  Kazakhstan, Azerbaijan, Angola, Lao PDR, Somalia and Honduras, among
  others). WHO no longer publishes the polio 3rd dose (`POL3`) or the
  earlier meningococcal A code (`MENA_C`; `MEN_A_CONJ` now carries
  WUENIC), and has dropped four development-group aggregates; polio is
  not modelled. The dataset is built by the new
  `data-raw/WHO_vaccination_routine.R` from
  `inst/extdata/data-raw/coverage-data.xlsx`.

- Routine and campaign coverage fixes from an audit of every country and
  disease:

  - The Cook Islands and Niue, which the World Bank does not classify,
    and territories without a WHO region take the region or income group
    of a parent, predecessor or neighbour (new
    `vaccination_country_proxies`), so they run.
  - Only the first measles dose is back-filled before its first report.
    MCV2 was back-filled from the measles introduction year where WUENIC
    reports it from 1980 (Russia, Croatia, the Netherlands, Singapore).
  - The 1970 coverage of the pre-1980 ramp is capped at the first
    reported value, so the ramp no longer rises to 1970 and falls to
    1980 (measles in Turkey, Korea, Georgia, Trinidad and Tobago; DTP in
    Turkey, Australia, Cyprus). Pertussis in Great Britain, Ireland,
    Sweden and West Germany, where coverage fell after the 1970s vaccine
    scares (Gangarosa et al. 1998), keeps the higher 1970 value.
  - Where DTP3 is reported in years without DTP1 (Sierra Leone and
    Liberia before 1999, Hong Kong, Macao and Bermuda before 2000-01),
    DTP1 takes the DTP3 value
    ([`fill_first_dose()`](https://jameel-institute.github.io/PREVAIL/reference/fill_first_dose.md)).
    DTP1 was zero there, which zeroed DTP3 as well.
  - Successor states and territories take the routine coverage of their
    predecessor or parent state for the years before their own first
    report
    ([`borrow_proxy_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/borrow_proxy_coverage.md),
    `vaccination_country_proxies`): Montenegro and Kosovo from Serbia,
    South Sudan from Sudan, Timor-Leste from Indonesia, territories from
    their parent state, and Andorra from Spain. Everyone born before
    their first report (2002-2020) was unvaccinated.
  - South Sudan’s borrowed Sudan coverage is capped at its 2006
    household survey (new `vaccination_proxy_caps`: DTP1 43.6%, DTP3
    24.0%, measles 43.3%), so it no longer sits at Sudan’s 0.8-0.9 and
    falls to 0.35 at its first report in 2007.
  - A first dose is back-filled before 1980 however late its first
    report; the 1995 limit (`max_first_year`) applies to second and
    later doses only (Nauru measles, first reported 1997).
  - Diphtheria and pertussis back-fills start no later than 1974, when
    the Expanded Programme on Immunization began with DTP, as EPI50 does
    (Shattock et al. 2024). Doc years of 1977-78 gave two-year ramps
    from 0 to 70-90% in Malaysia, Fiji, Sri Lanka, Tonga and Tuvalu.
  - A booster coverage below half of both the previous and the next
    year’s value is a one-year reporting error and is interpolated
    ([`drop_coverage_glitches()`](https://jameel-institute.github.io/PREVAIL/reference/drop_coverage_glitches.md);
    Armenia 2020, 4% between 92% and 90%).
  - Campaigns follow the rule of DynaMICE, the LSHTM measles model of
    VIMC
    ([`sia_stratum_coverage()`](https://jameel-institute.github.io/PREVAIL/reference/sia_stratum_coverage.md),
    new arguments `sia_reach` and `sia_never_reached` of the wrappers;
    Auzenbergs et al. Lancet Glob Health 2023): doses go at random to
    the target population, except 7.7% of each cohort
    (`sia_never_reached`) who are reached only once everyone else has
    had a campaign dose, and coverage above 1 (0.996, the cap of the
    packaged data) is set to 0.95. The zero-dose share of a cohort is
    worked out from its routine dose 1 and earlier campaigns, so
    repeated campaigns take it down to 7.7% and no further. Given to
    every stratum alike and capped only at 0.996, repeated campaigns
    took cohorts with 20-50% routine coverage to 95-100% ever vaccinated
    in 58 countries (Chad, Somalia, DRC, Afghanistan, Haiti); under
    DynaMICE’s rule they level off at about 92% (1 - 0.077).
    `sia_reach = "capped"` keeps the rule this branch first used, for
    sensitivity: coverage capped at `sia_max_coverage` (0.9) and
    zero-dose children reached at `sia_zero_dose_reach` (0.65) times the
    coverage of vaccinated children, the same ones in each campaign;
    with `sia_zero_dose_reach = NA, sia_max_coverage = 0.996` it gives
    the old behaviour.
  - In low- and lower-middle-income countries a booster without a
    documented start year now starts in the first year of its reported
    coverage (2018 or later) instead of 1980
    ([`booster_start_years()`](https://jameel-institute.github.io/PREVAIL/reference/booster_start_years.md));
    most added their boosters after 2005, and WHO recommended all three
    in 2017. High- and upper-middle-income countries keep 1980. A
    booster with no reported coverage takes 0.95 of the dose before it
    (the median ratio where coverage is reported) instead of all of it.
  - An introduction year before 1950 is no longer moved to 1950 at zero
    coverage: the ramp runs from the true introduction year and starts
    at its 1950 value (Great Britain diphtheria from 1941, West Germany
    from 1934, Finland from 1943, Italy from 1939, and the doc’s 1945
    for high-income countries of the Americas).
  - National diphtheria and pertussis start years for high-income
    countries whose programmes began before or after the doc’s 1950
    (`data-raw/dtp_introduction_years.csv`): diphtheria in France 1938,
    Australia 1940, New Zealand 1941, Japan 1948, Denmark 1950 and
    Norway 1952; pertussis in Australia 1942, New Zealand 1960 and
    Denmark 1961. 1950 cohorts now have 0.30 diphtheria coverage in
    France, 0.25 in New Zealand and 0.19 in Australia.
  - MCV2 starts at its documented introduction year (29 countries,
    `dose` 2 in `vaccination_introduction_years`, from the measles
    history file and `data-raw/mcv2_introduction_years.csv`), rising
    linearly to its first reported value over five years (or by its
    first report, if sooner). WUENIC reports MCV2 from 2000 at the
    earliest (Finland 2016, Canada 2012, France 2010), so cohorts that
    had two doses from 1982-96 had one. Elsewhere MCV2 starts at its
    first report.
  - After a vaccine’s last WUENIC year its last WUENIC value is carried
    forward, and administrative and official figures after it are no
    longer used (for 2024 they moved coverage by more than 5 points in
    Azerbaijan, Madagascar, Sudan, Syria, Nicaragua and San Marino). A
    later WUENIC release replaces this.

- Campaign (SIA) coverage in `VIMC_vaccination_sia` is corrected and now
  built by `data-raw/sia_campaigns.R`.

  - The table came from the EPI50 pipeline, which counts fully
    vaccinated persons: campaign doses were divided by the routine
    schedule (2 for measles and rubella, 3 for diphtheria and pertussis,
    4 for polio). PREVAIL gives a campaign as one dose, so coverage is
    now doses over the population again.
  - EPI50 took campaigns from VIMC wherever VIMC covered a country-year,
    and those were not in the table, so the countries VIMC models
    (China, Nigeria, India, Pakistan, DRC, Bangladesh and others) had no
    measles, rubella or MenA campaigns. VIMC’s campaign coverage is
    added for those country-years (new column `source`).
  - Measles, diphtheria and pertussis campaigns are built from the raw
    WIISE file instead of the EPI50 export.
    - Ages are parsed from the age group text, including months, ranges,
      “\<”, “\>”, “+” and labels (school-age, women of childbearing age,
      adults). A row whose ages cannot be read gets a default (measles
      1-14, diphtheria and pertussis 1-4 for DTP and pentavalent, 5-14
      for DT and Td) and is listed in
      `data-raw/sia_campaign_age_defaults.csv`, so whole-population Td
      campaigns (THA 2015, HTI, MLI, DZA) no longer sit on age 0.
    - Doses are those reported, else coverage times target, else
      coverage times the population in the target ages, which recovers
      the small Caribbean and Central American and the 1990s follow-up
      measles campaigns.
    - For diphtheria and pertussis the doses are shared over the rounds
      recorded for a campaign (persons reached); infant-only doses and
      under-five vaccination weeks, which are routine intensification,
      are dropped. The DT_TD and PER typo codes are included.
    - A WIISE measles campaign is dropped only where VIMC has measles
      campaigns in that country-year (PER 1997 and NIC 1998 return).
    - Two Russian adult Td campaign years (1993-94) from the literature
      are added, with the other 1990s Newly Independent States
      placeholders left out (`data-raw/sia_campaigns_literature.csv`).

- Diphtheria immunity, rebuilt on the existing strata (see
  [`?vaccine_parameters`](https://jameel-institute.github.io/PREVAIL/reference/vaccine_parameters.md)
  and `data-raw/immunity_parameters.R`):

  - The short-term stratum of a dose is antitoxin at or above 0.1 IU/mL.
    Its mean duration now depends on the number of doses: 3.6 years
    after the primary series, 14.9 after one booster and 36.2 after two
    or more (the time for the geometric mean to fall below 0.1 IU/mL,
    2.5, 10.3 and 25.1 years, Kitamura et al. 2022, divided by log 2).
  - The long-term stratum (basic protection) no longer wanes back to
    unvaccinated (was 66 years), so vaccinees stay vaccinated for life.
    Long-term protection is 0.5 after the primary series, 0.7 after one
    booster and 0.9 after two or more (was 0.5 and 0.8).
  - Each dose takes the table row tagged with its own number where there
    is one
    ([`vaccine_strata_parameters()`](https://jameel-institute.github.io/PREVAIL/reference/vaccine_strata_parameters.md)),
    so the first diphtheria booster uses its own row; other diseases are
    unchanged.
  - Infection immunity is lifelong (was 10 years): natural immunity was
    maintained by repeated exposure, and 82% of Dutch adults born before
    vaccination still had at least 0.01 IU/mL in 2006-07 (Swart et
    al. 2016).

- New arguments for fitting, in
  [`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md)
  and so
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md):
  `vaccine_duration_scale` (multiplies every vaccine waning duration),
  `long_term_protection_odds` (multiplies the odds of long-term vaccine
  protection) and `infection_immunity_years` (`Inf` for lifelong; `NULL`
  uses the table). They are recorded in the run’s `assumptions`.
  [`data_load_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/data_load_process_wrapper.md)
  passes further arguments on with `...`.

- [`write_immunity_json()`](https://jameel-institute.github.io/PREVAIL/reference/write_immunity_json.md)
  writes `null` for a waning duration that is infinite.

- Endemic burn-in before 1950. New argument `burn_in_years` in
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
  (default 100 years for diphtheria and pertussis, none for measles):
  the model is run before 1950 with the 1950 population, no vaccination
  and transmission at `R0`, and the run starts from each age group’s
  resulting immunity
  ([`endemic_burn_in()`](https://jameel-institute.github.io/PREVAIL/reference/endemic_burn_in.md)).
  Without it everyone alive in 1950 started susceptible and the first
  epidemic overshot the endemic state (98% of every age group of the
  United Kingdom infected with diphtheria by 1951 at R0 4). Measles
  keeps no burn-in: at its R0 the overshoot gives nearly the same state
  within a few years.

- New outputs for the final diphtheria and pertussis banks (existing
  outputs are unchanged):

  - `by_age` and `snapshots` split vaccine protection by stratum:
    `immune_vaccine_short` and `immune_vaccine_long` (for diphtheria, at
    or above 0.1 IU/mL and basic protection), and `vaccinated_short` and
    `vaccinated_long`.
  - [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
    returns `recent_doses`: by single year of age at the start of each
    snapshot year, the share who had a dose (routine or campaign) in the
    past 1, 2 and 5 years, and for pertussis the same for acellular and
    whole-cell doses
    ([`recent_doses()`](https://jameel-institute.github.io/PREVAIL/reference/recent_doses.md)).
    It is computed from the model’s inputs, since the strata lose time
    since dose. The new `pertussis_ap_history` (built by
    `data-raw/pertussis_ap_history.R`) gives the year each of 28
    countries switched to acellular vaccine for infants.
  - `params$history$sia` holds the campaign coverage used.

- Missing case years are no longer zero cases. A year with no WHO report
  between two reported years takes cases interpolated linearly between
  them, and years after the last report carry the last reported value
  forward, as coverage is; a reported zero stays zero
  ([`impute_missing_cases()`](https://jameel-institute.github.io/PREVAIL/reference/impute_missing_cases.md)).
  This applies to every disease and to both `transmission_history`
  options (under `"reported_cases_only"` a missing year used to give no
  infections at all). Whether transmission is on is still set by
  reported years only. The `infections` table of
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
  has a new column `cases_used`.

- Scheduled DTP boosters without WHO coverage are no longer dropped.
  France, Austria and Ireland report no booster coverage, and the United
  States, Finland and Germany only the 4th dose, although their
  schedules have more. Such a booster now takes the coverage of the dose
  before it (DTP3 for a first booster) from `booster_since`; where WHO
  does report booster coverage it is a median 94-96% of DTP3.
  [`dtp_booster_schedule()`](https://jameel-institute.github.io/PREVAIL/reference/dtp_booster_schedule.md)
  returns a new column `coverage_reported`.

- Pertussis boosters start in their documented years instead of all
  in 1980. The new `dtp_booster_history` (built by
  `data-raw/dtp_booster_history.R`, each row sourced) gives the start
  year of pertussis-containing boosters by country and age for 19
  countries, for example the United Kingdom’s preschool booster from
  2001, Sweden’s from 2007 and the Dutch 11-month dose from 1953.
  `booster_since` now defaults to `"history"` (see
  [`booster_start_years()`](https://jameel-institute.github.io/PREVAIL/reference/booster_start_years.md));
  boosters without a documented year, and all diphtheria boosters, still
  start in 1980. A year keeps the old behaviour.

- Routine coverage before 1980 is back-filled by a simpler, documented
  rule (replacing the one-row ramp from `vaccination_pre1980`, which is
  no longer used).

  - From 1980, WUENIC as is, with documented antigen-specific overrides
    in the new `vaccination_overrides`: United Kingdom and Ireland
    diphtheria from 1980 from diphtheria-containing coverage (WUENIC
    DTP3 follows pertussis uptake; used until WUENIC DTP3 reaches it,
    then WUENIC), and Swedish pertussis 1980-1995 set to 0 (no vaccine).
    Each row has a source.
  - Before 1980, per dose, linear from 0 at the introduction year to the
    method doc’s 1970 coverage (`vaccination_pre1980_doc`, by disease,
    income group and WHO region) to the dose’s first reported value. The
    introduction year is the doc’s, or a documented country year of high
    or medium confidence (`vaccination_introduction_years`); years
    before 1950 are moved to 1950.
  - Every dose is back-filled from its own first reported year, not only
    doses present in the first WUENIC year, so countries whose DTP or
    measles series starts after 1980 (ex-Soviet and central European
    countries) no longer have zero coverage before it. Doses first
    reported after 1995 (MCV2 in most countries) are not back-filled.
    Boosters are not given before 1980.
  - Tables are built by `data-raw/pre1980_backfill.R` from the CSVs in
    `data-raw/`.

- New
  [`modelled_seroprevalence()`](https://jameel-institute.github.io/PREVAIL/reference/modelled_seroprevalence.md):
  the share of a serosurvey age band expected to test seropositive, from
  the immunity by age of
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md),
  allowing for assay sensitivity and specificity, vaccine-protected
  people without detectable antibody and maternal antibody in infants.

- New
  [`serosurvey_loglik()`](https://jameel-institute.github.io/PREVAIL/reference/serosurvey_loglik.md):
  binomial or beta-binomial log-likelihood of seropositive counts by age
  band. Together these are what fitting `reporting_fraction` and
  `coverage_accuracy` to serosurveys needs.

- [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md)
  has a new argument `snapshot_years`, and returns immunity by age at
  the start of each of those years (`snapshots`), so that one run serves
  every serosurvey in a country. It also returns modelled infections by
  year and age group (`infections_by_age`).

- DTP booster doses. Diphtheria and pertussis now give the booster doses
  in the country’s latest WHO schedule as doses 4 to 6 after the primary
  series (`dtp_boosters = TRUE`, the default; `FALSE` gives the primary
  series only, as in 0.2.0). Each booster adds two vaccination strata,
  so the odin model is unchanged.

  - Boosters are the scheduled ages after the first three, before age 18
    (adult, pregnancy, travel and catch-up doses are excluded). For
    pertussis only boosters with pertussis antigen count (DTwP, DTaP,
    Tdap), not Td or DT.
  - Coverage is the WHO 4th to 6th diphtheria-containing dose. These
    data start in 2018, so before then each booster’s coverage is the
    same share of DTP3 as in its first years of data, from
    `booster_since` (default 1980). A booster with no coverage data is
    left out (the United States reports only the 4th dose), and a
    reported coverage of exactly 0 is treated as missing (the United
    Kingdom’s teenage booster is 0 in 2022 and 2023).
  - Boosters use the full-schedule row of the vaccine table (diphtheria
    6, pertussis 5).
  - In the 13 JICVP settings (state at the start of 2025), diphtheria R
    falls where the schedule has boosters: United Kingdom 1.90 to 1.78,
    Palestine 1.68 to 1.45, Guatemala 1.83 to 1.73; effective
    susceptibility among 20 to 59 year olds falls by 1 to 23 points. Six
    settings have no boosters in their WHO schedule and are unchanged.
    Diphtheria R is still above 1 in most settings, which is for the
    serosurvey fits to resolve.

- Whole-cell pertussis vaccine. The pertussis rows of the vaccine table
  are from studies of acellular vaccine. New rows tagged `DTwP` give a
  whole-cell primary series the same protection and twice the waning
  durations (8 and 16 years against 4 and 8); sources are in
  `vaccine_protection.xlsx` and
  [`?vaccine_parameters`](https://jameel-institute.github.io/PREVAIL/reference/vaccine_parameters.md).
  These are provisional, meant to be estimated. New argument
  `pertussis_vaccine`: `"schedule"` (default) takes the type from the
  country’s WHO schedule, which is one recent snapshot, so the type is
  applied to every year. Pertussis R stays at 1 (it is taken to
  circulate every year); infections in 2015 to 2024 fall by 2 to 7% in
  the 13 settings.

- Natural immunity and vaccine waning can be varied for fitting with the
  existing `custom_disease_parameters`
  (`natural immunity waning period`) and `custom_vaccine_parameters`,
  both passed through
  [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md).

- Countries with an empty age group (nobody aged 100 and over in Mali,
  Niger and the Central African Republic, or the oldest years in
  Bonaire, Micronesia and Niue) no longer fail with “missing value where
  TRUE/FALSE needed”: the population-weighted contact matrix divided
  zero by zero for those groups and now uses the unweighted mean there.
  Results for every other country are unchanged.

## PREVAIL 0.2.0

This version rebuilds how the historical inputs (1950 to the present
day) are made, so that the starting immunity PREVAIL produces can be
used directly, and fixes several problems in the model equations
(below).

- OJ Watson is now the maintainer; Arran Hamlet stays as an author and
  the package’s original creator. Added the MIT `LICENSE` file that
  DESCRIPTION already referred to.

### The reporting assumption is now an explicit option

- New argument `transmission_history` in
  [`data_load_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/data_load_process_wrapper.md)
  and
  [`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md):
  - `"circulating_years"` (the new default): transmission is on in every
    year with at least `circulation_threshold` (default 2) reported
    cases per million people, and before reporting starts; off
    otherwise. Pertussis is treated as circulating every year.
  - `"reported_cases_only"`: case reporting is taken to be complete.
    Transmission is switched off at the first reported case and only
    reported cases are seeded. This is what 0.1.0 did.
- `circulation_threshold = 0` keeps transmission on throughout.
  `WHO_seed_switch` is deprecated: `FALSE` now means this, with a
  warning.
- New argument `reporting_fraction` (default 1): seeded infections are
  the reported cases divided by it. This is where an estimated reporting
  level can slot in later.
- New argument `coverage_accuracy` (default 1): a multiplier on the odds
  of being vaccinated.
- New argument `vaccine_waning`: `"default"` switches waning of measles
  vaccine protection off and uses the vaccine parameter table for other
  diseases; `"table"` gives the 0.1.0 behaviour; `"none"` switches it
  off.
- New argument `coverage_source`: `"wuenic"` (default) uses the
  WHO/UNICEF estimate where there is one; `"median"` takes the median of
  the administrative, official and WUENIC figures as 0.1.0 did.
- `R0` must now be a single number.

### Fixes

- Dose ages from the WHO schedule are converted row by row. Before,
  every dose got the median of the whole column read in its own unit
  (the United Kingdom’s first measles dose was given at 20 years).
- Coverage is converted to a daily rate that gives the reported coverage
  by the time a cohort leaves the age group. Before, 90% reported gave
  about 70% in the model and nothing could exceed about 82%.
- The second DTP dose has a coverage (interpolated between DTP1 and
  DTP3). Before, its rate was zero and nobody could have more than one
  dose.
- Vaccine protection is assigned to the right strata (short-term on odd
  strata, long-term on even), each dose uses its own row of the table
  and each stratum its own waning rate. Before, one pertussis stratum
  had a protection of 1.75.
- Births, deaths and migration are carried forward after the last UN WPP
  year (2023). Before, they were zero.
- [`prepare_future_data()`](https://jameel-institute.github.io/PREVAIL/reference/prepare_future_data.md):
  introductions in more than one year are each made once (10, 0, 10 gave
  3,660), and `relative_coverage` now scales coverage rather than the
  daily rate.
- Supplementary immunisation activities are indexed by year correctly (a
  clash with routine years made some settings, such as Sudan measles,
  fail), can give a further dose to people already vaccinated, and
  diphtheria and pertussis campaigns are no longer dropped.
- A vaccine introduced before 1950 is treated as introduced in 1950
  rather than ignored until 1980.
- [`data_load_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/data_load_process_wrapper.md)
  now calls
  [`custom_data_process_wrapper()`](https://jameel-institute.github.io/PREVAIL/reference/custom_data_process_wrapper.md).
  The two had drifted: the former divided maternal protection and the
  proportion severe by 100 and did not set the case fatality ratios used
  in projections.
- Case fatality ratios are converted to daily probabilities of death,
  and the proportion of severe cases with complications uses its own row
  of the disease parameter table.
- Custom vaccine parameters reach the model (they arrived as `NA`).
- All three DTP doses use the primary-series row of the vaccine table
  (diphtheria `dose` 1, pertussis `dose` 3). The second row (diphtheria
  6, pertussis 5) is protection after the full schedule with boosters,
  which the model does not represent. Doses 1 and 2 therefore get
  primary-series protection, which overstates it; partial-course values
  belong in the table as their own rows. Boosters are not modelled: they
  need their own strata (with the booster row’s values) rather than a
  different mapping.
- Seeded cases are placed by age in proportion to the population without
  random sampling, so the same inputs give the same parameters.
- Windows binaries removed from `src/`.
- Documented that routine doses are given at a constant rate across the
  whole age group they fall in, so with five-year age groups an infant
  dose is given from birth to age 5
  ([`?coverage_to_daily_rate`](https://jameel-institute.github.io/PREVAIL/reference/coverage_to_daily_rate.md)).
- The pkgdown site and repository links point at jameel-institute
  (`https://jameel-institute.github.io/PREVAIL/`).

### Model equations

- The model no longer outputs `Reff`. It was the unweighted mean of the
  age groups’ row sums of a next-generation matrix, not a reproduction
  number, and the most expensive calculation in each step. Use
  [`effective_reproduction_number()`](https://jameel-institute.github.io/PREVAIL/reference/effective_reproduction_number.md)
  on the model state.
- Ageing is drawn from a binomial distribution and vaccination is
  stochastic by default (`stochastic_vaccination = 1`), so whole people
  move. Before, ageing moved a fixed fraction of each compartment and
  parts of people were left in E and I that could never recover (the
  binomial draws truncate them).
- The force of infection on age group `i` uses the infectious share of
  each contacted age group `j` (`sum_j C[i, j] I_j / N_j`). The contact
  matrix is a per-person mixing matrix (rows sum to one), but the model
  divided by the population of the susceptible’s own age group (`N_i`),
  so small age groups (the elderly) faced a force of infection several
  times too high and large ones too low. The reproduction number is
  unchanged (the two next-generation matrices have the same eigenvalue);
  who gets infected is not.
- Susceptibles in the long-term stratum of a dose wane to unvaccinated,
  as the other compartments already did and as the model’s comments
  describe. Before, S alone went from the long-term stratum of dose `d`
  to the short-term stratum of dose `d - 1`, which has more protection
  (measles 93% after 90%). This only matters where vaccine protection
  wanes (diphtheria and pertussis by default).
- Maternal protection works. It was applied to the infectiousness of
  infants rather than their susceptibility, and the share of mothers
  vaccinated or immune was read at the infant age group (always zero),
  so it did nothing. It now reduces the force of infection on age groups
  up to `age_maternal_protection_ends` by `protection_weight_vacc` times
  the share of women of reproductive age vaccinated and never infected,
  plus `protection_weight_rec` times the share ever infected. For
  measles in five-year age groups that is up to about 15% off the 0-4s’
  force of infection (protection to 9 months, so 15% of the age group).
  [`effective_reproduction_number()`](https://jameel-institute.github.io/PREVAIL/reference/effective_reproduction_number.md)
  takes the same reduction (`maternal`), and
  [`summarise_immunity()`](https://jameel-institute.github.io/PREVAIL/reference/summarise_immunity.md)
  passes it in.
- Seeded infections go into E (so they take the severe/non-severe split)
  rather than straight into I, and are placed across ages and
  vaccination strata in proportion to effective susceptibles on the day,
  rather than in the unvaccinated stratum of each age group in
  proportion to population and capped at who was there. Under
  `"reported_cases_only"` many reported cases could not be placed before
  (355,000 of the United Kingdom’s in the 1980s). `new_case` counts
  seeded infections when they become infectious, like any other
  infection. The placement is a binomial draw for each age group and
  stratum (odin has no multinomial), so the number seeded is exact on
  average and in a deterministic run, and within sampling noise in any
  one stochastic run.

### New functions

- [`effective_reproduction_number()`](https://jameel-institute.github.io/PREVAIL/reference/effective_reproduction_number.md):
  the dominant eigenvalue of the next-generation matrix. The model’s
  `Reff` output is not a reproduction number and should not be used as
  one.
- [`summarise_immunity()`](https://jameel-institute.github.io/PREVAIL/reference/summarise_immunity.md):
  susceptibility and immunity by age and source from a model state.
- [`run_immunity_history()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_history.md):
  runs the historical period for a country and disease and returns the
  present-day state with diagnostics (R today, susceptibility by age,
  immunity by source, modelled infections against reported cases,
  achieved against reported coverage).
- [`run_immunity_ensemble()`](https://jameel-institute.github.io/PREVAIL/reference/run_immunity_ensemble.md)
  and
  [`write_immunity_json()`](https://jameel-institute.github.io/PREVAIL/reference/write_immunity_json.md):
  the same over a grid of R0, coverage accuracy and seeds, written as
  JSON.

### Tests

- The package now has tests (`tests/testthat`). Set
  `PREVAIL_SKIP_SLOW_TESTS=true` to skip those that run the model over
  the whole historical period.
