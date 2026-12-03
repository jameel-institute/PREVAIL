# Builds dtp_booster_history: documented start years of DTP booster doses by country and age.
# Run from the package root: source("data-raw/dtp_booster_history.R")
# Inputs: data-raw/dtp_booster_history.csv (pertussis boosters, from the pertussis vaccination history notes; each row
# has its source) and data-raw/diph_boosters_2026.csv (diphtheria boosters: ESEN/ESEN2 schedules, national sources
# and WHO introduction flags, compiled for the 2026 rebuild). Diphtheria rows are kept where the year is known:
# `year_type` "introduction" is the start year, "at_or_before" a year by which the booster was given (WHO flags start
# in 2002), which booster_start_years() uses as an upper bound on its default. Adult boosters are not modelled.
pert <- read.csv("data-raw/dtp_booster_history.csv", stringsAsFactors = FALSE)
pert$year_type <- "introduction"
dip <- read.csv("data-raw/diph_boosters_2026.csv", stringsAsFactors = FALSE)
ages <- data.frame(vaccine = c("DIPH_BOOSTER_2YL", "DIPH_BOOSTER_CHILD", "DIPH_BOOSTER_ADOL"),
                   age_min = c(1, 3, 10), age_max = c(2.99, 9.99, 17.99))
dip <- merge(dip[grepl("^[0-9]+$", dip$year) & dip$year_type %in% c("introduction", "at_or_before"), ], ages,
             by = "vaccine")
dip <- data.frame(disease = "diphtheria", iso3 = dip$iso3, age_min = dip$age_min, age_max = dip$age_max,
                  from_year = as.integer(dip$year),
                  source = trimws(paste(dip$source, dip$url_or_doi, sep = "; "), whitespace = "[; ]"),
                  note = dip$note, year_type = dip$year_type, stringsAsFactors = FALSE)
dtp_booster_history <- rbind(pert, dip[order(dip$iso3, dip$age_min), ])
rownames(dtp_booster_history) <- NULL
save(dtp_booster_history, file = "data/dtp_booster_history.rda", compress = "xz")
