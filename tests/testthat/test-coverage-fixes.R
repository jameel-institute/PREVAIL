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
