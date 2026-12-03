# Builds VIMC_vaccination_sia, the campaign (SIA) coverage PREVAIL uses by default.
# Run from the package root: source("data-raw/sia_campaigns.R")
#
# Inputs:
# - inst/extdata/data-raw/sia_coverage.csv: the WHO WIISE campaign file (identical to the copy in the EPI50 pipeline,
#   Shattock et al. 2024). Measles, diphtheria and pertussis campaigns are built from it here.
# - epi50_sia_fvps.csv: the SIA table exported from the EPI50 pipeline by PREVAIL_sia_source_script.R in
#   github.com/arranhamlet/epi50-vaccine-impact. Its coverage is fully vaccinated persons, i.e. doses divided by the
#   number of doses in the routine schedule (config/regimen.yaml). Used for rubella, MenA and polio only.
# - vimc_epi50_campaigns.csv: VIMC's campaign doses for measles, rubella and MenA, from the coverage file in the same
#   repository (VIMC orderly report adhoc-epi50-impact, 18 March 2024), years up to 2024 as in EPI50.
# - sia_campaigns_literature.csv: campaigns missing from WIISE, from published sources.
# - sia_new_rows_2026.csv: campaigns of 2020-25 not in the WIISE file, in its format (321 rows), from the WHO
#   immunization data portal (V_SIA_MAIN_MR and AD_SIA_CONDUCTED, pulled 2 Dec 2026), with portal rows that duplicate
#   rows of the WIISE file left out.
#
# PREVAIL gives a campaign as one dose to everyone reached, so coverage is doses over the population at each age.
# - wpp2024_population_2024_2025.csv: UN WPP 2024 medium-variant population by single age (thousands, 1 July) for
#   2024 and 2025, from WPP2024_PopulationBySingleAgeSex_Medium_2024-2100.csv.gz (population.un.org/wpp), because
#   PREVAIL's UN_WPP_population_total holds the estimates only, which end in 2023.
#
# Campaigns after 2025 are dropped. Coverage is capped at EPI50's 0.996.

library(data.table)
max_coverage <- 0.996
last_year <- 2025

# ---- Population by single age (thousands) ----
pop_wide <- as.data.table(PREVAIL::UN_WPP_population_total)
pop <- melt(pop_wide[, c("iso3", "year", paste0("x", 0:100)), with = FALSE], id.vars = c("iso3", "year"),
            variable.name = "age", value.name = "pop")
pop[, age := as.integer(sub("x", "", age))]
proj <- fread("data-raw/wpp2024_population_2024_2025.csv")
proj <- melt(proj, id.vars = c("iso3", "year"), variable.name = "age", value.name = "pop")
proj[, age := as.integer(sub("x", "", age))]
estimate_years <- unique(pop$year)
pop <- rbind(pop, proj[!year %in% estimate_years])
stopifnot(max(pop$year) >= last_year)
setkey(pop, iso3, year, age)

# ---- WIISE rows for measles, diphtheria and pertussis ----
# Interventions as in EPI50's config/vaccine_dict.yaml, plus the DT_TD and PER typo codes and the dose-specific
# DTP catch-up codes (DTPCV1/2, DTPHIBHEPB1/2), which EPI50 leaves out. TT (tetanus only) stays out.
pertussis_products <- c("dtap", "dtaphibhepbipv", "dtp", "dtpcv1", "dtpcv2", "dtpcv3", "dtpcv4", "dtphepb", "dtphib",
                        "dtphibhepb", "dtphibhepb1", "dtphibhepb2", "dtphibhepb3", "dtphibhepbipv", "dtwp", "penta_td",
                        "tdap_s", "tdpipv", "per")
products <- list(
  measles = c("measles", "mr", "mmr", "mr_mmr", "m_mr", "m_mmr", "mmr_polio"),
  dip = c("diphteria", "dt", "dt_td", "dt_tdt", "td_s", "tdipv_s", setdiff(pertussis_products, "per")),
  per = pertussis_products
)

raw <- rbind(
  fread("inst/extdata/data-raw/sia_coverage.csv", colClasses = list(numeric = c("TARGET", "DOSES", "COVERAGE"))),
  fread("data-raw/sia_new_rows_2026.csv", colClasses = list(numeric = c("TARGET", "DOSES", "COVERAGE")))
)
setnames(raw, tolower(names(raw)))
raw <- raw[, .(area = toupper(iso3_code), product = tolower(intervention_code), type = activity_type_code,
               status = activity_status, round = activity_round, age_group = tolower(trimws(activity_age_group)),
               target = fifelse(target > 0, target, NA_real_), doses = doses, pct = coverage,
               year = fcoalesce(done_start_year, plan_start_year))]
raw <- raw[product %in% unlist(products) & !status %in% c("Cancelled", "Postponed") & type != "ROUTINE" &
             area %in% pop$iso3 & !is.na(year) & year >= 1980 & year <= last_year]
raw[, id := .I]

# ---- Ages ----
# Years or months (weeks), ranges, "<", ">" and "+". Ages are completed years, so 6-59 months is ages 0 to 4.
labels <- list(
  c("all ages", 0, 99), c("adolescen", 10, 19), c("elderly", 60, 99), c("adult", 15, 49), c("child", 1, 14),
  c("school|grade|elementary", 5, 14), c("primary", 6, 11), c("secondary", 12, 17),
  c("cbaw|wcba|women|female|partum|pregnan|mother", 15, 49), c("worker|farmer|police|driver|ministerial|hcw|military|staff", 15, 49)
)
parse_age <- function(txt) {
  if (txt == "+38 y+") txt <- "9-38 m"  # AFG 1994, 9 to 38 months
  txt <- sub("6/12", "6 m", txt, fixed = TRUE)
  tok <- regmatches(txt, gregexpr("(<|>=|>|=<)?\\s*[0-9]+(\\.[0-9]+)?\\s*[ymwd]?(?![a-z])", txt, perl = TRUE))[[1]]
  if (grepl("grade|cohort", txt)) tok <- character()  # grade 9, birth cohorts: not ages
  lo <- hi <- NA_real_
  if (length(tok)) {
    num <- as.numeric(sub("^\\D*([0-9.]+).*$", "\\1", tok))
    unit <- sub("^.*[0-9.]\\s*([ymwd]?)$", "\\1", tok)
    for (i in rev(seq_along(unit))) if (unit[i] == "") unit[i] <- if (i < length(unit)) unit[i + 1] else "y"
    # "9-5 y" is 9 months to 5 years
    if (length(tok) > 1 && !grepl("[ymwd]$", tok[1]) && num[1] > num[2] && unit[2] == "y") unit[1] <- "m"
    yrs <- num / c(y = 1, m = 12, w = 52.18, d = 365)[unit]
    lt <- grepl("^(<|=<)", tok)
    gt <- grepl("^>", tok) | (length(tok) == 1 && grepl("\\+", txt))
    lo <- min(yrs); hi <- max(yrs)
    if (length(tok) == 1 && lt) lo <- 0
    if (any(gt)) hi <- 99
    if (any(lt)) hi <- hi - 1e-6
  }
  for (l in labels) {
    # Only adults and the elderly add to a numeric range; other labels are used when there are no numbers
    if (grepl(l[1], txt) && (!length(tok) || l[1] %in% c("adult", "elderly"))) {
      lo <- min(lo, as.numeric(l[2]), na.rm = TRUE); hi <- max(hi, as.numeric(l[3]), na.rm = TRUE)
    }
  }
  c(lo = if (is.finite(lo)) floor(lo + 1e-9) else NA, hi = if (is.finite(hi)) min(floor(hi + 1e-9), 99) else NA)
}
ages <- data.table(age_group = unique(raw$age_group))
ages[, c("lo", "hi") := as.list(parse_age(age_group)), by = age_group]
raw <- merge(raw, ages, by = "age_group")
stopifnot(!anyNA(raw$lo) == !anyNA(raw$hi))

# One row per product and disease it counts for
long <- rbindlist(lapply(names(products), function(d) raw[product %in% products[[d]], .(disease = d), by = id]))
raw <- merge(long, raw, by = "id")
setkey(raw, id, disease)

# Rows whose ages cannot be parsed get a default: measles 1-14; diphtheria and pertussis 1-4 for the child
# combinations (DTP, pentavalent) and 5-14 for DT and Td. They are logged in sia_campaign_age_defaults.csv.
raw[, default := is.na(lo)]
raw[default & disease == "measles", c("lo", "hi") := .(1L, 14L)]
raw[default & disease != "measles", c("lo", "hi") := if (product %in% pertussis_products) .(1L, 4L) else .(5L, 14L),
    by = product]

# A default that holds fewer people than the reported doses is widened to ages 1-49 (THA 2015 Td, 15 million doses)
pop_cum <- cbind(0, t(apply(as.matrix(pop_wide[, paste0("x", 0:100), with = FALSE]), 1, cumsum)))
pop_row <- match(paste(raw$area, raw$year), pop_wide[, paste(iso3, year)])
pop_default <- 1000 * (pop_cum[cbind(pop_row, raw$hi + 2)] - pop_cum[cbind(pop_row, raw$lo + 1)])
raw[default & !is.na(doses) & doses > pop_default, c("lo", "hi") := .(1L, 49L)]

# Infant routine intensification is not a campaign: diphtheria and pertussis doses to infants only (ages 0) and
# vaccination weeks for under-fives. Measles keeps its infant campaigns and vaccination weeks.
routine <- raw$disease != "measles" & (raw$hi == 0 | (raw$type == "VACWEEK" & raw$hi < 5))
raw <- raw[!routine]

# Several rounds of one campaign (same country, product, age group and type, in consecutive years) are recorded as
# separate rows. For diphtheria and pertussis the doses are shared across the rounds, which gives persons reached;
# measles activities are one dose each.
setorder(raw, disease, area, product, age_group, type, year)
raw[, chain := cumsum(c(TRUE, diff(year) > 1)), by = .(disease, area, product, age_group, type)]
raw[, rounds := if (disease[1] == "measles") 1L else max(1L, uniqueN(round[!is.na(round) & round != ""])),
    by = .(disease, area, product, age_group, type, chain)]

# Reported doses, else coverage x target, else coverage x population in the target ages (coverage is a percentage)
span <- raw[, .(age = lo:hi), by = .(id, disease)]
span <- merge(span, raw[, .(id, disease, area, year)], by = c("id", "disease"))
span <- merge(span, pop, by.x = c("area", "year", "age"), by.y = c("iso3", "year", "age"))
span[, pop := pop * 1000]
span[, share := pop / sum(pop), by = .(id, disease)]
raw[, pop_target := span[raw, sum(pop), on = .(id, disease), by = .EACHI]$V1]
raw[, doses := fcoalesce(doses, pct * target / 100, pmin(pct, 100) / 100 * pop_target)]
raw <- raw[doses > 0]
raw[, doses := doses / rounds]

# Spread over the target ages by population, sum within country-year-age and divide by the population
span <- merge(span, raw[, .(id, disease, doses)], by = c("id", "disease"))
span <- span[, .(doses = sum(doses * share), pop = pop[1]), by = .(area, disease, year, age)]
wiise <- span[, .(area, year, age, coverage = pmin(doses / pop, max_coverage), disease, vaccine = disease,
                  source = "wiise")]
wiise <- wiise[coverage > 0]

fwrite(unique(raw[default == TRUE, .(area, year, disease, product, age_group, doses = round(doses),
                                     lo_default = lo, hi_default = hi)])[order(disease, area, year)],
       "data-raw/sia_campaign_age_defaults.csv")

# ---- Other diseases from the EPI50 export (rubella, MenA, polio): doses = coverage x schedule ----
schedule <- c(rubella = 2, mena = 1, opv = 4, ipv = 4)
epi50 <- as.data.table(read.csv("data-raw/epi50_sia_fvps.csv", stringsAsFactors = FALSE))
epi50 <- epi50[!disease %in% c("measles", "dip", "per")]
stopifnot(all(epi50$vaccine %in% names(schedule)))
epi50[, coverage := pmin(coverage * schedule[vaccine], max_coverage)]
epi50[, source := "wiise"]

# ---- VIMC campaigns (measles, rubella, MenA) ----
vimc <- as.data.table(read.csv("data-raw/vimc_epi50_campaigns.csv", stringsAsFactors = FALSE))
vimc[, disease := c(Measles = "measles", Rubella = "rubella", MenA = "mena")[disease]]
vimc <- vimc[cohort_size > 0, .(fvps_adjusted = sum(fvps_adjusted), cohort_size = sum(cohort_size)),
             by = .(area = country, disease, year, age)]
vimc <- vimc[, .(area, year, age, coverage = pmin(fvps_adjusted / cohort_size, max_coverage), disease,
                 vaccine = disease, source = "vimc")][coverage > 0]

# A WIISE measles campaign is dropped only where VIMC has measles campaigns in that country-year
# (the other diseases never overlap: EPI50 took VIMC's rubella and MenA campaigns first)
overlap <- wiise[, paste(area, disease, year)] %in% vimc[, paste(area, disease, year)]
wiise <- wiise[!(disease == "measles" & overlap)]
stopifnot(!any(wiise[, paste(area, disease, year)] %in% vimc[, paste(area, disease, year)]),
          !any(epi50[, paste(area, disease, year)] %in% vimc[, paste(area, disease, year)]))

# ---- Campaigns missing from WIISE, from the literature (rows with a coverage) ----
# Coverage is the share of each single year of age in the band. A literature row replaces other sources at the same
# country, year and age (GBR 1994: the school campaign reached ages 5-16 at 92%, WIISE holds 5-14 at 87%).
lit <- as.data.table(read.csv("data-raw/sia_campaigns_literature.csv", stringsAsFactors = FALSE))
lit <- lit[!is.na(coverage)]
lit <- lit[, .(age = age_min:age_max), by = .(area = iso3, year, disease, coverage)][
  , .(area, year, age, coverage, disease, vaccine = disease, source = "literature")]
lit_key <- lit[, paste(area, disease, year, age)]
wiise <- wiise[!paste(area, disease, year, age) %in% lit_key]
epi50 <- epi50[!paste(area, disease, year, age) %in% lit_key]
vimc <- vimc[!paste(area, disease, year, age) %in% lit_key]

cols <- names(vimc)
VIMC_vaccination_sia <- as.data.frame(rbind(wiise[, ..cols], epi50[, ..cols], vimc, lit[, ..cols]))
VIMC_vaccination_sia <- VIMC_vaccination_sia[order(VIMC_vaccination_sia$disease, VIMC_vaccination_sia$area,
                                                   VIMC_vaccination_sia$year, VIMC_vaccination_sia$age), ]
rownames(VIMC_vaccination_sia) <- NULL

save(VIMC_vaccination_sia, file = "data/VIMC_vaccination_sia.rda", compress = "xz", version = 2)
