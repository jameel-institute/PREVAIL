# Builds pertussis_ap_history: the first year acellular pertussis vaccine was used for the infant series, by country.
# Run from the package root: source("data-raw/pertussis_ap_history.R")
# Input: data-raw/pertussis_ap_history.csv (from the pertussis vaccination history notes; low-confidence years, GRC
# and HRV, are left out).
pertussis_ap_history <- read.csv("data-raw/pertussis_ap_history.csv", stringsAsFactors = FALSE)
save(pertussis_ap_history, file = "data/pertussis_ap_history.rda", compress = "xz")
