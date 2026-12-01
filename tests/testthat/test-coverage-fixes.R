# Fixes from the routine and campaign coverage audit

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
  rc <- custom_data_process_wrapper("HRV", "measles", R0 = 15, year_end = 2000)$history$routine_coverage
  expect_true(all(rc[as.character(1950:1979), 2] == 0))
})
