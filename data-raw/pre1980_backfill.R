# Builds the packaged data for the pre-1980 routine coverage back-fill:
#   vaccination_pre1980_doc, vaccination_introduction_years, vaccination_overrides, vaccination_country_proxies and
#   vaccination_proxy_caps.
# Run from the package root: source("data-raw/pre1980_backfill.R")
# Inputs (copied here from the vaccination history work): method_doc_pre1980_tables.csv and
# measles_history.csv, diphtheria_history.csv, pertussis_history.csv; mcv2_introduction_years.csv,
# dtp_introduction_years.csv, country_proxies.csv and proxy_coverage_caps.csv.

first_number <- function(x) {
  m <- regmatches(x, regexpr("[0-9]+(\\.[0-9]+)?", x))
  out <- rep(NA_real_, length(x))
  out[grepl("[0-9]", x)] <- as.numeric(m)
  out
}

# ---- the method doc tables ----
doc <- read.csv("data-raw/method_doc_pre1980_tables.csv", stringsAsFactors = FALSE)
pct <- function(x) {
  v <- first_number(x)
  # "<10%" is taken as half its bound
  ifelse(grepl("<", x), v / 2, v)
}
vaccination_pre1980_doc <- data.frame(
  disease = tolower(doc$disease),
  income_group = trimws(paste(doc$income_group, ifelse(grepl("Income", doc$income_group), "", "Income"))),
  who_region = doc$who_region,
  introduction_year = first_number(doc$introduction_year),
  starting_coverage_percent = pct(doc$starting_coverage),
  coverage_1970_percent = pct(doc$coverage_1970),
  introduction_text = doc$introduction_year,
  starting_coverage_text = doc$starting_coverage,
  coverage_1970_text = doc$coverage_1970,
  stringsAsFactors = FALSE
)

# ---- documented country introduction years (high or medium confidence only) ----
# (iso3, year) of the row in each history file that records the start of routine (or mass) vaccination with the
# first dose of the antigen modelled.
picks <- list(
  measles = list(antigen = "MCV1", keys = c(
    "AUS 1968", "GBR 1968", "USA 1963", "DEU 1970", "ITA 1976", "ROU 1979", "IND 1985", "CHN 1965", "THA 1984",
    "KEN 1980", "JPN 1966", "KOR 1965", "CAN 1963", "NLD 1976", "NOR 1983", "POL 1975", "OMN 1981", "HKG 1967",
    "SGP 1976", "LKA 1984", "NAM 1983")),
  diphtheria = list(antigen = "D-containing primary", keys = c(
    "SWE 1951", "FIN 1943", "NLD 1952", "IRL 1952", "DEU 1934", "POL 1960", "ITA 1939")),
  pertussis = list(antigen = "wP primary", keys = c(
    "BEL 1950", "CHN 1978", "DEU 1964", "FRA 1959", "GBR 1957", "IRL 1952", "KOR 1955", "NLD 1953", "NOR 1952",
    "SVN 1959", "SWE 1953", "TUR 1968"))
)
intro <- do.call(rbind, lapply(names(picks), function(d) {
  h <- read.csv(paste0("data-raw/", d, "_history.csv"), stringsAsFactors = FALSE)
  h <- h[h$antigen == picks[[d]]$antigen & paste(h$iso3, h$year) %in% picks[[d]]$keys, ]
  stopifnot(nrow(h) == length(picks[[d]]$keys), all(h$confidence %in% c("high", "medium")))
  data.frame(iso3 = h$iso3, disease = d, introduction_year = h$year, confidence = h$confidence,
             source = h$source, note = h$note, stringsAsFactors = FALSE)
}))
# the one other documented start: mass immunisation of children in Great Britain from 1941 (a campaign row)
dh <- read.csv("data-raw/diphtheria_history.csv", stringsAsFactors = FALSE)
g <- dh[dh$iso3 == "GBR" & dh$antigen == "campaign" & dh$year == 1941, ]
stopifnot(nrow(g) == 1, g$confidence %in% c("high", "medium"))
intro <- rbind(intro, data.frame(iso3 = "GBR", disease = "diphtheria", introduction_year = 1941,
                                 confidence = g$confidence, source = g$source, note = g$note))
# national diphtheria and pertussis introduction years found since (high-income countries whose programmes started
# before or after the doc's 1950 for high-income Europe and Western Pacific), in dtp_introduction_years.csv
dtp <- read.csv("data-raw/dtp_introduction_years.csv", stringsAsFactors = FALSE)
stopifnot(all(dtp$confidence %in% c("high", "medium")),
          !any(paste(dtp$iso3, dtp$disease) %in% paste(intro$iso3, intro$disease)))
intro <- rbind(intro, data.frame(iso3 = dtp$iso3, disease = dtp$disease, introduction_year = dtp$year,
                                 confidence = dtp$confidence, source = dtp$source, note = dtp$note))
intro$dose <- 1L

# ---- documented introduction of the second measles dose (MCV2) ----
# Introduction rows (coverage 0) of MCV2 in measles_history.csv rated high or medium, and five years found since
# (Finland, Ireland, France, New Zealand, Greece) in mcv2_introduction_years.csv. Without them MCV2 starts at WUENIC's first
# MCV2 year (2000 or later), 10-30 years after the dose was introduced in many high-income countries.
mh <- read.csv("data-raw/measles_history.csv", stringsAsFactors = FALSE)
mcv2 <- mh[mh$antigen == "MCV2" & mh$coverage_pct %in% c("0", 0) & mh$confidence %in% c("high", "medium"), ]
extra <- read.csv("data-raw/mcv2_introduction_years.csv", stringsAsFactors = FALSE)
stopifnot(!any(extra$iso3 %in% mcv2$iso3), all(extra$confidence %in% c("high", "medium")))
mcv2 <- rbind(mcv2[, c("iso3", "year", "confidence", "source", "note")], extra)
intro <- rbind(intro, data.frame(iso3 = mcv2$iso3, disease = "measles", introduction_year = mcv2$year,
                                 confidence = mcv2$confidence, source = mcv2$source, note = mcv2$note, dose = 2L))

# Pertussis coverage fell in the 1970s after vaccine safety scares in Great Britain, Ireland, Sweden and West Germany
# (Gangarosa et al. Lancet 1998;351:356-61, doi 10.1016/S0140-6736(97)04334-1), so their 1970 coverage was above the
# first reported value. Elsewhere the 1970 value is capped at the first reported value.
scare <- intro$disease == "pertussis" & intro$iso3 %in% c("GBR", "IRL", "SWE", "DEU")
stopifnot(sum(scare) == 4)
intro$fell_before_first_report <- scare

# ---- introduction years documented for the 2026 rebuild ----
# introduction_years_2026.csv (literature search, one row per country and vaccine with its source) overrides the years
# above where it has a high- or medium-confidence year (DNK MMR 1987, LUX 1986, BEL 1985, GRC 1981, AUT 1974, CHE
# 1976, ...). Where a country and vaccine have two rows the first is the one used (the others are alternatives or, for
# DNK 1976, Greenland only). The acellular switch years (AP_SWITCH) are not back-fill years and are not used here.
new <- read.csv("data-raw/introduction_years_2026.csv", stringsAsFactors = FALSE)
map <- data.frame(vaccine = c("MCV1", "MCV2", "DIPH_PRIMARY", "PERT_WP"),
                  disease = c("measles", "measles", "diphtheria", "pertussis"), dose = c(1L, 2L, 1L, 1L))
new$row <- seq_len(nrow(new))
new <- merge(new[!is.na(new$year) & new$confidence %in% c("high", "medium"), ], map, by = "vaccine")
new <- new[order(new$row), ]
new <- new[!duplicated(new[, c("iso3", "disease", "dose")]), ]
new <- data.frame(iso3 = new$iso3, disease = new$disease, introduction_year = new$year, confidence = new$confidence,
                  source = trimws(paste(new$source, new$url_or_doi, sep = "; "), whitespace = "[; ]"),
                  note = new$note, dose = new$dose, fell_before_first_report = FALSE, stringsAsFactors = FALSE)
key <- function(x) paste(x$iso3, x$disease, x$dose)
new$fell_before_first_report <- intro$fell_before_first_report[match(key(new), key(intro))] %in% TRUE
intro <- rbind(intro[!key(intro) %in% key(new), ], new)
vaccination_introduction_years <- intro[order(intro$disease, intro$dose, intro$iso3), ]
rownames(vaccination_introduction_years) <- NULL

# ---- antigen-specific coverage overrides from 1980 ----
# GBR and IRL diphtheria: WUENIC DTP3 follows pertussis uptake; the diphtheria-containing (DT) coverage is higher.
# Anchors are from diphtheria_history.csv and are interpolated linearly between years (the last value is held); the override applies from
# 1980 to `override_to` (2030 for diphtheria: no fixed end), and WUENIC is used from the year it first reaches the override value.
# SWE pertussis: no pertussis vaccine 1979-1995, so coverage is 0 for 1980-1995 although WUENIC DTP3 is 99%.
anch <- function(iso, years) {
  r <- dh[dh$iso3 == iso & dh$antigen == "D-containing primary" & dh$year %in% years & dh$coverage_pct != "", ]
  stopifnot(nrow(r) == length(years))
  r <- r[match(years, r$year), ]
  data.frame(iso3 = iso, disease = "diphtheria", year = r$year, coverage_percent = as.numeric(r$coverage_pct),
             override_to = 2030L, source = paste0(r$source, " (", r$confidence, "); ", r$note), stringsAsFactors = FALSE)
}
gbr <- anch("GBR", c(1980, 1981, 1991))
irl <- anch("IRL", c(1980, 1985, 1990, 1995))
# primary doses 1 and 3 take the same value (the share completing the primary course)
both_doses <- function(x) {
  do.call(rbind, lapply(c(1, 3), function(d) data.frame(x[, 1:2], dose_order = d, x[, -(1:2)], stringsAsFactors = FALSE)))
}
sw <- read.csv("data-raw/pertussis_history.csv", stringsAsFactors = FALSE)
sw <- sw[sw$iso3 == "SWE" & sw$year == 1979 & sw$antigen == "wP primary", ]
stopifnot(nrow(sw) == 1)
swe <- data.frame(iso3 = "SWE", disease = "pertussis", year = c(1980L, 1995L), coverage_percent = 0,
                  override_to = 1995L, source = paste0(sw$source, " (", sw$confidence, "); ", sw$note),
                  stringsAsFactors = FALSE)
# Measles (2026 review): MCV2 before its first WUENIC report in FIN, SWE, NOR, DNK and GBR, moved from the year it was
# delivered to the year the same birth cohort reaches PREVAIL's MCV2 age (12 years in SWE is 7 in PREVAIL, so 5 years
# earlier), with a 0 anchor where the school-age dose started after its documented introduction; and DEU MCV1
# 1980-90, where WUENIC looks West-only: 0.20 x 0.95 (East, compulsory) + 0.80 x WUENIC (low confidence)
measles <- read.csv("data-raw/measles_overrides_2026.csv", stringsAsFactors = FALSE)
vaccination_overrides <- rbind(both_doses(gbr), both_doses(irl), both_doses(swe), measles)
rownames(vaccination_overrides) <- NULL

# ---- parent, predecessor or neighbour of countries without their own region, income group or early data ----
vaccination_country_proxies <- read.csv("data-raw/country_proxies.csv", stringsAsFactors = FALSE)
stopifnot(!anyDuplicated(vaccination_country_proxies$iso3), all(nzchar(vaccination_country_proxies$note)))

# ---- documented upper limits on a borrowed proxy series ----
# South Sudan borrows Sudan's national coverage before its first report (2007), but the south's coverage was far
# lower: the 2006 Southern Sudan Household Health Survey found DTP3 24% against 55% for Sudan as a whole.
vaccination_proxy_caps <- read.csv("data-raw/proxy_coverage_caps.csv", stringsAsFactors = FALSE)
stopifnot(all(vaccination_proxy_caps$iso3 %in% vaccination_country_proxies$iso3),
          !anyDuplicated(vaccination_proxy_caps[, c("iso3", "disease", "dose_order")]))

for (name in c("vaccination_pre1980_doc", "vaccination_introduction_years", "vaccination_overrides",
               "vaccination_country_proxies", "vaccination_proxy_caps")) {
  save(list = name, file = file.path("data", paste0(name, ".rda")), compress = "xz", version = 2)
}
