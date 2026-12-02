# Builds vaccine_parameters and updates the immunity rows of disease_parameters.
# Run from the package root: source("data-raw/immunity_parameters.R")
#
# Values are the recommended values of the serosurvey-calibration review (supplementary parameter table, 2 Dec 2026);
# the references for each are in its `source`. Waning durations are means of exponential strata: a median time `T`
# (half have left) is a mean of T / log(2).
#
# Measles. One-dose protection depends on the age at MCV1: 0.85 where it is given at 9-11 months (field VE median 84%,
# Uzicanin & Zimmerman 2011; seroconversion RR 0.93 against 12 months, Carazo et al. 2020) and 0.93 at 12 months or
# later; two doses 0.97. There is no short-term step (no study shows protection falling 7-8 points within 15-25 years;
# Hughes et al. 2020), so short-term protection equals long-term protection and the short-term stratum lasts a year.
# Long-term waning 500 years for both doses (France 455 y, England ~2500 y, Berlin ~320 y; Schenk et al. 2021 find the
# same seropositivity decay after either dose). PREVAIL does not apply measles vaccine waning unless asked
# (`vaccine_waning = "table"` or `measles_waning_years`).
#
# Diphtheria. The short-term stratum is antitoxin at or above 0.1 IU/mL, median 1.0 y after 1-2 doses (assumption), 2.5
# after 3, 10.3 after 4 (Kitamura et al. 2022) and 15 after 5 or more (Kitamura's 25.1 y is its weakest row; Dutch
# six-dose cohorts and European adults give 10-14 y, Swart et al. 2016, Berbers et al. 2021). Protection against
# infection and onward transmission is 0.40 with 3 or more doses (Truelove et al. 2020: no protection against
# colonisation, 60% less transmission; 1 - sqrt(0.4) per direction), 0.30 after 1-2 doses (partial against full VE),
# 0.25 in the long-term stratum after 1-4 doses and 0.30 after 5 or more; the long-term stratum does not wane (adult
# antitoxin half-life 19-27 y). The 1-2 dose long-term value has no source of its own and takes the 3-4 dose value.
#
# Pertussis. Acellular primary series 0.85 for 4 y then 0.30 for 8 y; acellular booster 0.90 for 4 y then 0.30 for
# 8 y (about 6 protected years, against 10.5 before); whole-cell primary series 0.90 for 8 y then 0.30 for 16 y, and
# a whole-cell booster row equal to it (whole-cell countries used the acellular booster row before).
row <- function(vaccine, disease, dose, short_w, long_w, short_p, long_p, source) {
  data.frame(vaccine = vaccine, disease = disease,
             parameter = c("short_term_waning", "long_term_waning", "short_term_protection", "long_term_protection"),
             value = c(short_w, long_w, short_p, long_p), unit = c("years", "years", "proportion", "proportion"),
             dose = dose, source = source, stringsAsFactors = FALSE)
}
measles_src <- "Uzicanin & Zimmerman 2011 J Infect Dis 204:S133; Carazo et al. 2020 BMC Infect Dis 20:251; Hughes et al. 2020 Vaccine 38:460; Franconeri et al. 2023 Vaccine 41:5797; Schenk et al. 2021 Lancet Infect Dis 21:286"
dip_src <- "Truelove et al. 2020 Clin Infect Dis 71:89; Kitamura et al. 2022 Hum Vaccin Immunother 18:2099700; Swart et al. 2016 PLoS One 11:e0148605; Hammarlund et al. 2016 Clin Infect Dis 62:1111"
per_src <- "Witt et al. 2012; Klein et al. 2012; McGirr & Fisman 2015 Pediatrics 135:331; Wendelboe et al. 2005 Pediatr Infect Dis J 24:S58"
vaccine_parameters <- rbind(
  row("MCV1 9-11 months", "measles", 1, 1, 500, 0.85, 0.85, measles_src),
  row("MCV1 12+ months", "measles", 1, 1, 500, 0.93, 0.93, measles_src),
  row("MCV2", "measles", 2, 1, 500, 0.97, 0.97, measles_src),
  row("DTP", "diphtheria", 1, 1.0 / log(2), Inf, 0.30, 0.25, dip_src),
  row("DTP", "diphtheria", 3, 2.5 / log(2), Inf, 0.40, 0.25, dip_src),
  row("DTP", "diphtheria", 4, 10.3 / log(2), Inf, 0.40, 0.25, dip_src),
  row("DTP", "diphtheria", 5, 15 / log(2), Inf, 0.40, 0.30, dip_src),
  row("DTP", "pertussis", 3, 4, 8, 0.85, 0.30, per_src),
  row("DTP", "pertussis", 5, 4, 8, 0.90, 0.30, per_src),
  row("DTwP", "pertussis", 3, 8, 16, 0.90, 0.30, per_src),
  row("DTwP", "pertussis", 5, 8, 16, 0.90, 0.30, per_src)
)
rownames(vaccine_parameters) <- NULL

# Disease parameters. Infection immunity: diphtheria 50 years (finite: lifelong immunity cannot give the seronegative
# elderly of European surveys), pertussis 20 years (7-60), measles lifelong (Bolotin et al. 2022). Measles maternal
# protection ends at 4 months (median 3.8 months in infants of naturally immune mothers, Leuridan et al. 2010; Guerra
# et al. 2018). Measles incubation 12.5 days (Lessler et al. 2009); diphtheria incubation 1.4 days and colonisation
# 18.5 days (Truelove et al. 2020); pertussis R0 5.5.
load("data/disease_parameters.rda")
set <- function(dis, par, mean, lower, upper, source) {
  i <- disease_parameters$disease == dis & disease_parameters$parameter == par
  stopifnot(sum(i) == 1)
  disease_parameters$mean[i] <<- mean
  disease_parameters$lower[i] <<- lower
  disease_parameters$upper[i] <<- upper
  disease_parameters$source[i] <<- source
}
set("Diphtheria", "natural immunity waning period", 50, 20, Inf,
    "Swart et al. 2016 PLoS One 11:e0148605; di Giovine et al. 2013 Epidemiol Infect 141:132 (finite, ~50 y)")
set("Pertussis", "natural immunity waning period", 20, 7, 60, "Wendelboe et al. 2005 Pediatr Infect Dis J 24:S58")
set("Measles", "age maternal protection ends", 4, 2, 6,
    "Leuridan et al. 2010 BMJ 340:c1626; Guerra et al. 2018 Vaccine 36:1248; Wang et al. 2023 Nat Commun 14:1746")
set("Measles", "incubation period", 12.5, 11.8, 13.3, "Lessler et al. 2009 Lancet Infect Dis 9:291")
set("Diphtheria", "incubation period", 1.4, 1, 10, "Truelove et al. 2020 Clin Infect Dis 71:89")
set("Diphtheria", "infectious period", 18.5, 17.7, 19.4, "Truelove et al. 2020 Clin Infect Dis 71:89 (colonisation)")
set("Pertussis", "R0", 5.5, 5, 20, "serosurvey-calibration review 2026 (bank prior 5-20)")

save(vaccine_parameters, file = "data/vaccine_parameters.rda", compress = "xz")
save(disease_parameters, file = "data/disease_parameters.rda", compress = "xz")
