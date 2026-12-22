# Builds WHO_disease_reports: reported cases by country, year and disease (WHO/UNICEF JRF), 1980-2025.
# Run from the package root: source("data-raw/WHO_disease_reports.R")
# Input: data-raw/WHO_disease_reports_2026.csv, the reported cases export of the WHO immunization data portal
# (reported-cases-data.xlsx, pulled 2 Dec 2026; 2025 values provisional) in this table's format. It replaces the
# release built by inst/extdata/data-raw/read_raw_data_clean.R (1980-2024; polio is now "polio", not "poliomyelitis").
old <- as.data.frame(PREVAIL::WHO_disease_reports)
# the file is UTF-8 (three country names carry accents), and saying so marks those strings as UTF-8 in the saved data
new <- read.csv("data-raw/WHO_disease_reports_2026.csv", stringsAsFactors = FALSE, na.strings = c("", "NA"),
                encoding = "UTF-8")
stopifnot(identical(names(new), names(old)))
new$year <- as.integer(new$year)
new$cases <- as.numeric(new$cases)
WHO_disease_reports <- new[order(new$iso3, new$disease_short, new$year), ]
rownames(WHO_disease_reports) <- NULL
save(WHO_disease_reports, file = "data/WHO_disease_reports.rda", compress = "xz", version = 2)
