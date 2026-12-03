# Builds pertussis_ap_history: the first year acellular pertussis vaccine was used for the infant series, by country.
# Run from the package root: source("data-raw/pertussis_ap_history.R")
# Inputs: data-raw/pertussis_ap_history.csv (from the pertussis vaccination history notes, plus Greece 1997 from Makis
# et al. 2017; low-confidence years are left out) and the AP_SWITCH rows of data-raw/introduction_years_2026.csv (literature search for the 2026 rebuild),
# which add or replace a country's year where they document a different one with high or medium confidence (where
# the year is the same the existing row and its source are kept). Where a country has two documented
# years the later is used, the year aP replaced wP for the whole infant series (HRV: one aP dose in a mixed primary
# series from 2001, aP only from 2008), since cohorts primed mostly with wP wane as wP. Rows that are only a WHO
# introduction flag (CHE, GRC, LUX, RUS, ARM: low confidence, infant series or booster unknown) are not used.
pertussis_ap_history <- read.csv("data-raw/pertussis_ap_history.csv", stringsAsFactors = FALSE)
new <- read.csv("data-raw/introduction_years_2026.csv", stringsAsFactors = FALSE)
new <- new[new$vaccine == "AP_SWITCH" & !is.na(new$year) & new$year_type == "introduction" &
             new$confidence %in% c("high", "medium"), ]
new <- new[order(new$iso3, -new$year), ]
new <- new[!duplicated(new$iso3), ]
new <- data.frame(iso3 = new$iso3, ap_from = new$year, confidence = new$confidence,
                  source = trimws(paste(new$source, new$url_or_doi, sep = "; "), whitespace = "[; ]"),
                  stringsAsFactors = FALSE)
same <- paste(new$iso3, new$ap_from) %in% paste(pertussis_ap_history$iso3, pertussis_ap_history$ap_from)
new <- new[!same, ]
pertussis_ap_history <- rbind(pertussis_ap_history[!pertussis_ap_history$iso3 %in% new$iso3, ], new)
pertussis_ap_history <- pertussis_ap_history[order(pertussis_ap_history$iso3), ]
rownames(pertussis_ap_history) <- NULL
save(pertussis_ap_history, file = "data/pertussis_ap_history.rda", compress = "xz")
