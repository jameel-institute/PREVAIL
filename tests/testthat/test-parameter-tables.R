# Recommended values of the serosurvey-calibration review (supplementary_parameters.csv, 2 Dec 2026)
vp_value <- function(disease, vaccine, dose, parameter) {
  vp <- as.data.frame(vaccine_parameters)
  vp$value[vp$disease == disease & vp$vaccine == vaccine & vp$dose == dose & vp$parameter == parameter]
}

test_that("measles vaccine rows: dose-1 protection by MCV1 age, no short-term step, dose-2 waning as dose 1", {
  expect_equal(vp_value("measles", "MCV1 9-11 months", 1, "short_term_protection"), 0.85)
  expect_equal(vp_value("measles", "MCV1 9-11 months", 1, "long_term_protection"), 0.85)
  expect_equal(vp_value("measles", "MCV1 12+ months", 1, "short_term_protection"), 0.93)
  expect_equal(vp_value("measles", "MCV1 12+ months", 1, "long_term_protection"), 0.93)
  expect_equal(vp_value("measles", "MCV2", 2, "short_term_protection"), 0.97)
  expect_equal(vp_value("measles", "MCV2", 2, "long_term_protection"), 0.97)
  expect_equal(vp_value("measles", "MCV2", 2, "long_term_waning"), 500)
  expect_equal(vp_value("measles", "MCV1 12+ months", 1, "long_term_waning"), 500)
})

test_that("diphtheria vaccine rows", {
  expect_equal(vp_value("diphtheria", "DTP", 1, "short_term_protection"), 0.30)
  for (d in 3:5) expect_equal(vp_value("diphtheria", "DTP", d, "short_term_protection"), 0.40)
  expect_equal(vp_value("diphtheria", "DTP", 3, "long_term_protection"), 0.25)
  expect_equal(vp_value("diphtheria", "DTP", 4, "long_term_protection"), 0.25)
  expect_equal(vp_value("diphtheria", "DTP", 5, "long_term_protection"), 0.30)
  medians <- c(`1` = 1.0, `3` = 2.5, `4` = 10.3, `5` = 15)
  for (d in names(medians)) {
    expect_equal(vp_value("diphtheria", "DTP", as.numeric(d), "short_term_waning") * log(2), medians[[d]])
    expect_equal(vp_value("diphtheria", "DTP", as.numeric(d), "long_term_waning"), Inf)
  }
})

test_that("pertussis vaccine rows: aP and wP primary series and boosters", {
  rows <- list(c("DTP", 3, 0.85, 4, 0.30, 8), c("DTP", 5, 0.90, 4, 0.30, 8),
               c("DTwP", 3, 0.90, 8, 0.30, 16), c("DTwP", 5, 0.90, 8, 0.30, 16))
  for (r in rows) {
    d <- as.numeric(r[2])
    expect_equal(vp_value("pertussis", r[1], d, "short_term_protection"), as.numeric(r[3]))
    expect_equal(vp_value("pertussis", r[1], d, "short_term_waning"), as.numeric(r[4]))
    expect_equal(vp_value("pertussis", r[1], d, "long_term_protection"), as.numeric(r[5]))
    expect_equal(vp_value("pertussis", r[1], d, "long_term_waning"), as.numeric(r[6]))
  }
})

test_that("immunity and transmission rows of the disease table", {
  dp <- as.data.frame(disease_parameters)
  v <- function(disease, parameter) dp$mean[dp$disease == disease & dp$parameter == parameter]
  expect_equal(v("Measles", "age maternal protection ends"), 4)
  expect_equal(v("Measles", "natural immunity waning period"), 0)
  expect_equal(v("Diphtheria", "natural immunity waning period"), 50)
  expect_equal(v("Pertussis", "natural immunity waning period"), 20)
  expect_equal(v("Pertussis", "age maternal protection ends"), 2)
  expect_equal(v("Measles", "incubation period"), 12.5)
  expect_equal(v("Diphtheria", "incubation period"), 1.4)
  expect_equal(v("Diphtheria", "infectious period"), 18.5)
})

test_that("a country's measles dose-1 protection follows its MCV1 age, and the varied terms are arguments", {
  sdn <- custom_data_process_wrapper("SDN", "measles", R0 = 15, year_end = 2000)   # MCV1 at 9 months
  gbr <- custom_data_process_wrapper("GBR", "measles", R0 = 15, year_end = 2000)   # 12 months
  expect_equal(sdn$history$vaccine_strata$short_term_protection[1], 0.85)
  expect_equal(gbr$history$vaccine_strata$short_term_protection[1], 0.93)
  expect_equal(sdn$history$vaccine_strata$long_term_protection[2], 0.97)
  # measles waning is off unless asked for; measles_waning_years sets both doses
  expect_true(all(gbr$long_term_waning == 0))
  w <- custom_data_process_wrapper("GBR", "measles", R0 = 15, year_end = 2000, measles_waning_years = 200)
  expect_equal(w$history$vaccine_strata$long_term_waning_years, c(200, 200))
  # DTP waning scale and infection immunity
  d <- custom_data_process_wrapper("GBR", "diphtheria", R0 = 2.6, year_end = 2000, vaccine_duration_scale = 2,
                                   infection_immunity_years = 100)
  expect_equal(d$history$vaccine_strata$short_term_waning_years[3], 2 * 2.5 / log(2))
  expect_equal(d$input_data$infection_immunity_years, 100)
  expect_equal(custom_data_process_wrapper("GBR", "diphtheria", R0 = 2.6, year_end = 2000)$input_data$infection_immunity_years, 50)
})

test_that("maternal protection months and measles dose-1 efficacy can be set", {
  base <- custom_data_process_wrapper("GBR", "measles", R0 = 15, year_end = 2000, aggregate_age = FALSE)
  expect_equal(base$age_maternal_protection_ends, 1)
  expect_equal(base$protection_weight_rec, 4 / 12)
  m <- custom_data_process_wrapper("GBR", "measles", R0 = 15, year_end = 2000, aggregate_age = FALSE,
                                   maternal_protection_months = 9)
  expect_equal(m$age_maternal_protection_ends, 1)
  expect_equal(m$protection_weight_rec, 9 / 12)
  expect_equal(m$input_data$maternal_protection_months, 9)
  # dose 1 by MCV1 age (SDN 9 months, GBR 12 months); dose 2 unchanged
  sdn <- custom_data_process_wrapper("SDN", "measles", R0 = 15, year_end = 2000, measles_mcv1_efficacy = c(0.7, 0.8))
  gbr <- custom_data_process_wrapper("GBR", "measles", R0 = 15, year_end = 2000, measles_mcv1_efficacy = c(0.7, 0.8))
  expect_equal(sdn$history$vaccine_strata$short_term_protection[1], 0.7)
  expect_equal(gbr$history$vaccine_strata$short_term_protection[1], 0.8)
  expect_equal(gbr$history$vaccine_strata$long_term_protection[1], 0.8)
  expect_equal(gbr$history$vaccine_strata$long_term_protection[2], 0.97)
  one <- custom_data_process_wrapper("SDN", "measles", R0 = 15, year_end = 2000, measles_mcv1_efficacy = 0.75)
  expect_equal(one$history$vaccine_strata$short_term_protection[1], 0.75)
  expect_equal(one$input_data$mcv1_efficacy_9_11m, 0.75)
  expect_equal(one$input_data$mcv1_efficacy_12m, 0.75)
  expect_equal(nrow(as.data.frame(one$input_data)), 1)
  expect_equal(gbr$input_data$mcv1_efficacy_12m, 0.8)
  h <- run_immunity_history("GBR", "measles", R0 = 15, year_end = 1985, measles_mcv1_efficacy = c(0.7, 0.8),
                            maternal_protection_months = 6, keep_params = TRUE)
  expect_equal(h$params$input_data$year_end, 1985)
  expect_error(custom_data_process_wrapper("GBR", "measles", R0 = 15, year_end = 2000, measles_mcv1_efficacy = 1.2),
               "between 0 and 1")
  expect_error(custom_data_process_wrapper("GBR", "diphtheria", R0 = 2.6, year_end = 2000, measles_mcv1_efficacy = 0.8),
               "measles only")
  expect_error(custom_data_process_wrapper("GBR", "measles", R0 = 15, year_end = 2000, maternal_protection_months = 0),
               "positive")
})
