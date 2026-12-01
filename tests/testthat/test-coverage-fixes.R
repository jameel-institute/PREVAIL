# Fixes from the routine and campaign coverage audit

# routine coverage (proportion) by year and dose, from the parameter list
audit_coverage <- function(iso, disease, year_end = 2000) {
  key <- paste("audit", iso, disease, year_end)
  if (is.null(.cache[[key]])) {
    .cache[[key]] <- custom_data_process_wrapper(iso, disease, R0 = default_R0[[disease]],
                                                 year_end = year_end)$history$routine_coverage
  }
  .cache[[key]]
}

test_that("countries without an income group or WHO region take their proxy's", {
  expect_equal(country_region_income("COK"), list(region = "WPR", income = "HIC"))
  expect_equal(country_region_income("GUM"), list(region = "AMR", income = "HIC"))
  expect_equal(country_region_income("GBR"), list(region = "EUR", income = "HIC"))
  expect_false(is.null(pre1980_assumptions("measles", "NIU", PREVAIL::vaccination_pre1980_doc,
                                           PREVAIL::vaccination_introduction_years)))
  p <- PREVAIL::vaccination_country_proxies
  expect_true(all(p$proxy_iso3 %in% PREVAIL::PREVAIL_locations$iso))
  expect_false(any(duplicated(p$iso3)))
})

test_that("the Cook Islands and Niue run", {
  for (iso in c("COK", "NIU")) {
    p <- custom_data_process_wrapper(iso, "measles", R0 = 15, year_end = 2000)
    expect_true(all(p$history$routine_coverage >= 0))
  }
})

test_that("only the first measles dose is back-filled before its first report", {
  pv <- data.table::data.table(year = rep(1980:1982, 2), dose_order = rep(1:2, each = 3), vaccine = "MCV",
                               vaccine_description = "MCV", coverage = c(80, 85, 90, 30, 40, 50))
  out <- backfill_pre1980_coverage(pv, "measles", "RUS", year_start = 1950)
  expect_equal(min(out$year[out$dose_order == 2]), 1980)
  expect_lt(min(out$year[out$dose_order == 1]), 1980)
  rc <- audit_coverage("HRV", "measles")
  expect_true(all(rc[as.character(1950:1979), 2] == 0))
})

test_that("the 1970 anchor does not rise above the first reported value unless a fall is documented", {
  pv <- data.table::data.table(year = 1980:1982, dose_order = 1, vaccine = "MCV", vaccine_description = "MCV",
                               coverage = c(27, 30, 40))
  out <- backfill_pre1980_coverage(pv, "measles", "TUR", year_start = 1950)
  expect_true(all(diff(out$coverage[out$year <= 1980]) >= -1e-9))
  expect_lte(max(out$coverage[out$year < 1980]), 27 + 1e-9)
  # Great Britain's pertussis coverage was about 80% before the 1974 scare and 41% in 1980
  expect_gt(audit_coverage("GBR", "pertussis")["1970", 3], 0.6)
  expect_true(all(PREVAIL::vaccination_introduction_years$fell_before_first_report ==
                    (PREVAIL::vaccination_introduction_years$disease == "pertussis" &
                       PREVAIL::vaccination_introduction_years$iso3 %in% c("GBR", "IRL", "SWE", "DEU"))))
})

test_that("a missing DTP1 series takes DTP3 and no longer wipes DTP3", {
  pv <- data.table::data.table(year = c(1980, 1981, 1999, 1999), dose_order = c(3, 3, 1, 3),
                               vaccine = c("DTPCV3", "DTPCV3", "DTPCV1", "DTPCV3"), coverage = c(20, 30, 50, 40))
  out <- fill_first_dose(pv)
  expect_equal(out$coverage[out$dose_order == 1], c(20, 30, 50))
  expect_identical(fill_first_dose(pv[pv$dose_order == 1]), pv[pv$dose_order == 1])
  for (iso in c("SLE", "LBR", "HKG")) {
    rc <- audit_coverage(iso, "diphtheria")
    expect_gt(rc["1990", 3], 0.1, label = iso)
  }
})

test_that("successor states and territories borrow their proxy's coverage before their first report", {
  own <- data.table::data.table(year = 2006:2007, dose_order = 1, vaccine = "MCV1", coverage = c(90, 91))
  px <- data.table::data.table(year = c(2000:2007, 2000:2007), dose_order = rep(1:2, each = 8),
                               vaccine = rep(c("MCV1", "MCV2"), each = 8), coverage = 80)
  out <- borrow_proxy_coverage(own, px)
  expect_equal(sort(out$year[out$dose_order == 1]), 2000:2007)
  expect_equal(out$coverage[out$dose_order == 1 & out$year == 2006], 90)
  expect_equal(sort(out$year[out$dose_order == 2]), 2000:2007)
  expect_equal(country_proxy("MNE"), "SRB")
  expect_true(is.na(country_proxy("GBR")))
  # before their first report (2006, 2007, 2002) these had zero coverage
  for (x in list(c("MNE", "measles"), c("SSD", "diphtheria"), c("TLS", "pertussis"), c("XKX", "measles"))) {
    rc <- audit_coverage(x[1], x[2])
    expect_gt(rc["1995", 1], 0.3, label = paste(x, collapse = " "))
  }
  # a first dose first reported after 1995 is back-filled (Andorra through Spain, Nauru measles on its own)
  expect_gt(audit_coverage("NRU", "measles")["1990", 1], 0.3)
  expect_gt(audit_coverage("AND", "diphtheria")["1990", 3], 0.5)
})

test_that("DTP ramps start no later than the EPI in 1974", {
  doc <- PREVAIL::vaccination_pre1980_doc
  intro <- PREVAIL::vaccination_introduction_years
  expect_equal(pre1980_assumptions("diphtheria", "MYS", doc, intro)$introduction_year, 1974)
  expect_equal(pre1980_assumptions("measles", "MYS", doc, intro)$introduction_year, 1978)
  for (iso in c("MYS", "FJI", "LKA", "TON", "TUV")) {
    rc <- audit_coverage(iso, "diphtheria")
    expect_lt(max(diff(rc[as.character(1970:1981), 1])), 0.3, label = iso)
  }
})

test_that("a one-year drop in booster coverage is treated as missing", {
  pv <- data.table::data.table(year = c(2019:2022, 2019:2021), dose_order = c(4, 4, 4, 4, 5, 5, 5),
                               coverage = c(92, 4, 90, 91, 80, 30, 35))
  out <- drop_coverage_glitches(pv)
  expect_false(any(out$dose_order == 4 & out$year == 2020))
  expect_equal(nrow(out), 6)
  rc <- audit_coverage("ARM", "diphtheria", year_end = 2023)
  expect_gt(rc["2020", 4], 0.8)
})

test_that("campaigns follow DynaMICE: doses at random except a never-reached 7.7%", {
  h <- 0.077
  # no routine dose: every child is zero-dose, so the zero-dose stratum takes the campaign coverage
  sia <- data.frame(year = c(2000, 2002, 2004), age = c(1, 3, 5), coverage = c(1.2, 0.8, 0.8))
  out <- sia_stratum_coverage(sia)
  expect_equal(out$coverage[1], 0.95)                      # more doses than children: 0.95, as DynaMICE
  # the packaged coverage is capped at 0.996, which marks more doses than children too
  expect_equal(sia_stratum_coverage(data.frame(year = 2000, age = 1, coverage = 0.996))$coverage, 0.95)
  expect_equal(out$coverage_zero_dose[1], 0.95)
  # the same cohort (born 1999) again in 2002: 5% left with no dose, below 7.7%, so all doses go to the vaccinated
  expect_equal(out$coverage_zero_dose[2], 0)
  expect_equal(out$coverage_vaccinated[2], 0.8 / 0.95)
  # routine dose 1 at 0.4: z = 0.6, reachable children all at c / (1 - h)
  rf <- setNames(rep(0.4, 6), 1995:2000)
  out <- sia_stratum_coverage(data.frame(year = 2000, age = 1, coverage = 0.8), routine_first = rf,
                              first_dose_age = 0.75)
  expect_equal(out$coverage_vaccinated, 0.8 / (1 - h))
  expect_equal(out$coverage_zero_dose, 0.8 / (1 - h) * (0.6 - h) / 0.6)
  # doses balance: c = (1 - z) * vaccinated + z * zero-dose
  expect_equal(0.4 * out$coverage_vaccinated + 0.6 * out$coverage_zero_dose, 0.8)
  # repeated campaigns of coverage below 1 - h take a cohort's zero-dose share down to h and no further
  many <- data.frame(year = 2000:2009, age = 1:10, coverage = 0.9)
  out <- sia_stratum_coverage(many, routine_first = rf, first_dose_age = 0.75)
  expect_equal(0.6 * prod(1 - out$coverage_zero_dose), h)
  expect_error(sia_stratum_coverage(sia, never_reached = 1))

  # the previous rule, kept for sensitivity
  sia <- data.frame(year = c(2000, 2002, 2002, 2004), age = c(1, 3, 1, 5), coverage = c(0.99, 0.5, 0.95, 0.99))
  out <- sia_stratum_coverage(sia, rule = "capped")
  expect_equal(max(out$coverage), 0.9)
  # the cohort born 1999: reached 0.65 x 0.9 in 2000; 2002 (lower coverage) and 2004 (same) add nobody
  expect_equal(out$coverage_zero_dose[out$year == 2000], 0.65 * 0.9)
  expect_equal(out$coverage_zero_dose[out$year == 2002 & out$age == 3], 0)
  expect_equal(out$coverage_zero_dose[out$year == 2004], 0)
  expect_equal(out$coverage_zero_dose[out$year == 2002 & out$age == 1], 0.65 * 0.9)
  old <- sia_stratum_coverage(sia, rule = "capped", zero_dose_reach = NA, max_coverage = 0.996)
  expect_equal(old$coverage_zero_dose, old$coverage)
  expect_error(sia_stratum_coverage(sia, zero_dose_reach = 2))

  # the unvaccinated stratum takes the lower rate
  out <- sia_stratum_coverage(data.frame(year = 2000, age = 1, coverage = 0.8), routine_first = rf)
  rc <- matrix(0.3, 3, 2, dimnames = list(2000:2002, NULL))
  pop <- matrix(1000, 3, 101)
  rates <- build_vaccination_rates(rc, matrix(1, 3, 2), out, 2000:2002, n_vacc = 5, population = pop,
                                   aggregate_age = FALSE, new_age_breaks = NULL)
  sia_rates <- rates[rates$year == 2000 & rates$dim1 == 2, ]
  expect_lt(sia_rates$value[sia_rates$dim2 == 1], sia_rates$value[sia_rates$dim2 == 2])
})

test_that("campaigns leave each cohort's never-reached share in low-coverage countries", {
  p <- custom_data_process_wrapper("TCD", "measles", R0 = 15, year_end = 2023)
  s <- p$history$sia
  expect_true(all(s$coverage <= 1))
  # unless a campaign has more doses than reachable children (coverage above 1 - 0.077), a cohort's campaigns
  # together reach at most 1 - 0.077 of its children with no dose before them
  s$cohort <- s$year - s$age
  low <- tapply(s$coverage, s$cohort, max) <= 1 - 0.077
  reach <- tapply(s$coverage_zero_dose, s$cohort, function(x) 1 - prod(1 - x))
  expect_true(any(low))
  expect_lte(max(reach[low]), 1 - 0.077 + 1e-9)
  # the previous rule
  p <- custom_data_process_wrapper("TCD", "measles", R0 = 15, year_end = 2023, sia_reach = "capped")
  s <- p$history$sia
  expect_true(all(s$coverage <= 0.9))
  s$cohort <- s$year - s$age
  reach <- tapply(s$coverage_zero_dose, s$cohort, function(x) 1 - prod(1 - x))
  expect_lte(max(reach), 0.65 * 0.9 + 1e-9)
})

test_that("boosters without a documented start begin at their first report in low- and lower-middle-income countries", {
  b <- data.frame(age = c(1.5, 7, 13), coverage_dose = 4:6)
  rv <- data.frame(iso3 = "PNG", vaccine = c("DIPHCV4", "DIPHCV5"), year = c(2019, 2020), coverage = c(40, 30))
  expect_equal(booster_start_years(b, "PNG", "diphtheria", routine_vaccination = rv), c(2019, 2020, 2019))
  expect_equal(booster_start_years(b, "PNG", "diphtheria", routine_vaccination = rv[0, ]), rep(2018, 3))
  expect_equal(booster_start_years(b, "FRA", "diphtheria", routine_vaccination = rv), rep(1980, 3))
  rc <- audit_coverage("PNG", "diphtheria", year_end = 2023)
  if (ncol(rc) > 3) expect_true(all(rc[as.character(1980:2015), 4:ncol(rc)] == 0))
})

test_that("a ramp from before 1950 starts at its 1950 value", {
  pv <- data.table::data.table(year = 1980, dose_order = 1, vaccine = "DTP", vaccine_description = "DTPCV",
                               coverage = 80)
  out <- backfill_pre1980_coverage(pv, "diphtheria", "GBR", year_start = 1950)
  expect_gt(out$coverage[out$year == 1950], 10)
  expect_gt(audit_coverage("GBR", "diphtheria")["1950", 1], 0.1)
})

test_that("MCV2 starts at its documented introduction year", {
  intro <- PREVAIL::vaccination_introduction_years
  expect_true(all(c("FIN", "IRL", "CAN", "FRA", "GBR", "SWE", "NOR", "DEU", "ITA") %in%
                    intro$iso3[intro$disease == "measles" & intro$dose == 2]))
  pv <- data.table::data.table(year = rep(2000:2001, 2), dose_order = rep(1:2, each = 2), vaccine = "MCV",
                               vaccine_description = "MCV", coverage = c(95, 95, 80, 85))
  out <- backfill_pre1980_coverage(pv, "measles", "USA", year_start = 1950)
  d2 <- out[out$dose_order == 2]
  expect_equal(min(d2$year), 1989)
  expect_equal(d2$coverage[d2$year %in% c(1989, 1994, 1999)], c(0, 80, 80))
  fin <- audit_coverage("FIN", "measles", year_end = 2020)
  expect_gt(fin["1995", 2], 0.5)
  expect_true(all(fin[, 2] <= fin[, 1] + 1e-9))
})

test_that("the last WUENIC value is carried forward rather than administrative figures", {
  d <- data.frame(iso3 = "XXX", year = c(2022, 2023, 2024, 2024, 2023), vaccine = "MCV1",
                  vaccine_description = "Measles-containing vaccine, 1st dose", dose_order = 1,
                  coverage_category = c("WUENIC", "WUENIC", "ADMIN", "OFFICIAL", "ADMIN"),
                  coverage = c(80, 82, 60, 61, 99), disease = "measles")
  out <- process_vaccination_routine(d, "XXX", "measles")
  expect_equal(out$year, 2022:2023)
  expect_equal(out$coverage, c(80, 82))
  # a vaccine without any WUENIC keeps its other figures
  d$coverage_category <- "ADMIN"
  expect_equal(nrow(process_vaccination_routine(d, "XXX", "measles")), 3)
})

test_that("an MCV2 ramp reaches its first reported value by its first report", {
  pv <- data.table::data.table(year = rep(2000:2001, 2), dose_order = rep(1:2, each = 2), vaccine = "MCV",
                               vaccine_description = "MCV", coverage = c(95, 95, 80, 85))
  out <- backfill_pre1980_coverage(pv, "measles", "GBR", year_start = 1950)
  d2 <- out[out$dose_order == 2][order(year)]
  expect_lt(max(diff(d2$coverage)), 80 / 4 + 1e-9)
})

test_that("documented national diphtheria and pertussis starts replace the doc's 1950", {
  intro <- PREVAIL::vaccination_introduction_years
  dip <- intro[intro$disease == "diphtheria" & intro$dose == 1, ]
  expect_equal(dip$introduction_year[match(c("FRA", "AUS", "NZL", "JPN", "NOR"), dip$iso3)],
               c(1938, 1940, 1941, 1948, 1952))
  per <- intro[intro$disease == "pertussis" & intro$dose == 1, ]
  expect_equal(per$introduction_year[match(c("AUS", "NZL", "DNK"), per$iso3)], c(1942, 1960, 1961))
  # cohorts born in 1950 are no longer unvaccinated where vaccination started in the 1930s-40s
  expect_gt(audit_coverage("FRA", "diphtheria")["1950", 1], 0.2)
  expect_gt(audit_coverage("AUS", "pertussis")["1950", 1], 0.1)
  # and Norway, which started in 1952, has none in 1950
  expect_equal(audit_coverage("NOR", "diphtheria")["1950", 1], 0)
})

test_that("South Sudan's borrowed Sudan coverage is capped at its 2006 household survey", {
  px <- data.table::data.table(year = 2000:2001, dose_order = c(1, 3), coverage = c(90, 80))
  own <- data.table::data.table(year = 2007, dose_order = c(1, 3), coverage = c(35, 25))
  out <- borrow_proxy_coverage(own, px, cap = c("3" = 24))
  expect_equal(out$coverage[out$year == 2000], 90)
  expect_equal(out$coverage[out$year == 2001], 24)
  rc <- audit_coverage("SSD", "diphtheria", year_end = 2010)
  expect_lte(max(rc[as.character(1980:2006), 3]), 0.24 + 1e-9)
  expect_lte(max(rc[as.character(1980:2006), 1]), 0.436 + 1e-9)
  expect_lte(max(audit_coverage("SSD", "measles", year_end = 2010)[as.character(1980:2006), 1]), 0.433 + 1e-9)
})
