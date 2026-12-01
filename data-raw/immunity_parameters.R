# Updates the diphtheria rows of vaccine_parameters and the diphtheria duration of infection immunity in
# disease_parameters. Run from the package root: source("data-raw/immunity_parameters.R")
#
# Diphtheria vaccine strata. The short-term stratum of a dose is antitoxin at or above 0.1 IU/mL (full protection,
# WHO position paper 2017); its mean duration is the time for the geometric mean concentration to fall below
# 0.1 IU/mL (Kitamura et al. 2022, Hum Vaccin Immunother 18:2099700) divided by log(2), so that half have left the
# stratum by then: 2.5 years after 3 doses, 10.3 after 4 and 25.1 after 5 or more. The long-term stratum is basic
# protection (0.01 to 0.1 IU/mL) and does not wane back to unvaccinated (antitoxin half-life 19-27 years in adults,
# Amanna et al. 2007, Hammarlund et al. 2016). Long-term protection is the share still at or above 0.01 IU/mL: about
# half ten years after a primary series alone (Kitamura et al. 2022: the geometric mean falls below 0.01 IU/mL after
# 10.0 years), 0.7 after one booster (below 0.01 IU/mL after 22.5 years), 0.9 after two or more (above 0.01 IU/mL for
# 58 years; 97% of US adults at or above 0.01 IU/mL, Hammarlund et al. 2016). Short-term protection is unchanged.
load("data/vaccine_parameters.rda")
load("data/disease_parameters.rda")

vp <- vaccine_parameters[vaccine_parameters$disease != "diphtheria", ]
vp$source <- "inst/extdata/data-raw/vaccine_protection.xlsx (second sheet)"
src <- "Kitamura et al. 2022 Hum Vaccin Immunother 18:2099700; Hammarlund et al. 2016 Clin Infect Dis 62:1111; WHO 2017 diphtheria position paper"
dip <- expand.grid(parameter = c("short_term_waning", "long_term_waning", "short_term_protection", "long_term_protection"),
                   dose = c(3, 4, 5), stringsAsFactors = FALSE)
values <- list(
  `3` = c(2.5 / log(2), Inf, 0.97, 0.5),
  `4` = c(10.3 / log(2), Inf, 0.99, 0.7),
  `5` = c(25.1 / log(2), Inf, 0.99, 0.9)
)
dip$value <- unlist(lapply(c("3", "4", "5"), function(d) values[[d]]))
dip$vaccine <- "DTP"
dip$disease <- "diphtheria"
dip$unit <- ifelse(grepl("waning", dip$parameter), "years", "proportion")
dip$source <- src
vaccine_parameters <- rbind(dip[, names(vp)], vp)
rownames(vaccine_parameters) <- NULL

# Infection immunity to diphtheria is lifelong (0 = no waning): before vaccination most adults were immune through
# repeated, mostly subclinical or cutaneous, infection (Galazka 2000, J Infect Dis 181 Suppl 1:S2), and 82% of Dutch
# adults born before vaccination began still had at least 0.01 IU/mL in 2006-07 (Swart et al. 2016, PLoS One
# 11:e0148605). Pertussis stays at 10 years (4-20, Wendelboe et al. 2005).
row <- disease_parameters$disease == "Diphtheria" & disease_parameters$parameter == "natural immunity waning period"
disease_parameters$mean[row] <- 0
disease_parameters$lower[row] <- NA
disease_parameters$upper[row] <- NA
disease_parameters$source[row] <- "Galazka 2000 J Infect Dis 181 Suppl 1:S2; Swart et al. 2016 PLoS One 11:e0148605 (0 = lifelong)"

save(vaccine_parameters, file = "data/vaccine_parameters.rda", compress = "xz")
save(disease_parameters, file = "data/disease_parameters.rda", compress = "xz")
