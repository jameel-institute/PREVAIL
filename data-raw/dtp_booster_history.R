# Builds dtp_booster_history: documented start years of pertussis-containing booster doses by country and age.
# Run from the package root: source("data-raw/dtp_booster_history.R")
# Input: data-raw/dtp_booster_history.csv (from the pertussis vaccination history notes; each row has its source).
dtp_booster_history <- read.csv("data-raw/dtp_booster_history.csv", stringsAsFactors = FALSE)
save(dtp_booster_history, file = "data/dtp_booster_history.rda", compress = "xz")
