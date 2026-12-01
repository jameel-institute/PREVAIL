# Builds VIMC_vaccination_sia, the campaign (SIA) coverage PREVAIL uses by default.
# Run from the package root: source("data-raw/sia_campaigns.R")
#
# Inputs:
# - epi50_sia_fvps.csv: the SIA table exported from the EPI50 pipeline (Shattock et al. 2024) by
#   PREVAIL_sia_source_script.R in github.com/arranhamlet/epi50-vaccine-impact. It holds WIISE campaigns only for
#   country-years that VIMC does not cover, and its coverage is fully vaccinated persons, i.e. doses divided by the
#   number of doses in the routine schedule (EPI50 config/regimen.yaml).
# - vimc_epi50_campaigns.csv: VIMC's campaign doses for measles, rubella and MenA, from the coverage file in the same
#   repository (VIMC orderly report adhoc-epi50-impact, 18 March 2024), years up to 2024 as in EPI50.
#
# PREVAIL gives a campaign as one dose to everyone reached, so coverage here is doses over the population at each age.
# The WIISE rows are multiplied back by their schedule, and VIMC's campaigns are added for the country-years EPI50 took
# from VIMC. Both are capped at EPI50's maximum coverage of 0.996.

max_coverage <- 0.996

# Doses per fully vaccinated person in EPI50 (config/regimen.yaml)
schedule <- c(measles = 2, rubella = 2, mena = 1, dip = 3, dip_bx = 3, wper = 3, aper = 3, aper_bx = 3,
              opv = 4, ipv = 4)

wiise <- read.csv("data-raw/epi50_sia_fvps.csv", stringsAsFactors = FALSE)
stopifnot(all(wiise$vaccine %in% names(schedule)))
wiise$coverage <- pmin(wiise$coverage * schedule[wiise$vaccine], max_coverage)
wiise$source <- "wiise"

vimc <- read.csv("data-raw/vimc_epi50_campaigns.csv", stringsAsFactors = FALSE)
vimc$disease <- c(Measles = "measles", Rubella = "rubella", MenA = "mena")[vimc$disease]
vimc <- vimc[vimc$cohort_size > 0, ]
vimc <- aggregate(cbind(fvps_adjusted, cohort_size) ~ country + disease + year + age, data = vimc, FUN = sum)
vimc <- data.frame(
  area = vimc$country,
  year = vimc$year,
  age = vimc$age,
  coverage = pmin(vimc$fvps_adjusted / vimc$cohort_size, max_coverage),
  disease = vimc$disease,
  vaccine = vimc$disease,
  source = "vimc",
  stringsAsFactors = FALSE
)
vimc <- vimc[vimc$coverage > 0, ]

# EPI50 dropped WIISE campaigns wherever VIMC had data, so the two never share a country-year for one disease
key <- function(d) paste(d$area, d$disease, d$year)
stopifnot(!any(key(vimc) %in% key(wiise)))

VIMC_vaccination_sia <- rbind(wiise[, names(vimc)], vimc)
VIMC_vaccination_sia <- VIMC_vaccination_sia[order(VIMC_vaccination_sia$disease, VIMC_vaccination_sia$area,
                                                   VIMC_vaccination_sia$year, VIMC_vaccination_sia$age), ]
rownames(VIMC_vaccination_sia) <- NULL

save(VIMC_vaccination_sia, file = "data/VIMC_vaccination_sia.rda", compress = "xz", version = 2)
