# routine coverage (percent) of a dose by year, from the parameter list
pre1980_coverage <- function(iso, disease, dose = 3, years = 1950:2000) {
  key <- paste("pre1980", iso, disease)
  if (is.null(.cache[[key]])) {
    .cache[[key]] <- custom_data_process_wrapper(iso, disease, R0 = default_R0[[disease]],
                                                 year_end = 2000)$history$routine_coverage
  }
  100 * .cache[[key]][as.character(years), dose]
}

test_that("GBR diphtheria coverage in 1965 is near the UK series and above the old 41%", {
  new <- pre1980_coverage("GBR", "diphtheria", years = 1965)
  expect_gt(new, 41)
  expect_gt(new, 55)
  expect_lt(new, 80)
  # from 1980 the documented DT coverage replaces WUENIC DTP3 (78 in 1980, 79 in 1981), joining WUENIC later
  expect_equal(unname(pre1980_coverage("GBR", "diphtheria", years = 1980:1981)), c(78, 79), tolerance = 0.01)
  expect_gt(pre1980_coverage("GBR", "diphtheria", years = 1985), 80)
})

test_that("a country with no coverage before its first WUENIC dose now has some before 1980", {
  # LVA diphtheria was 0 until the first WUENIC year in the 1990s
  new <- pre1980_coverage("LVA", "diphtheria", years = 1950:1979)
  expect_gt(max(new), 50)
  expect_true(all(diff(new) >= -1e-9))
  d1 <- pre1980_coverage("LVA", "diphtheria", dose = 1, years = 1950:2000)
  d3 <- pre1980_coverage("LVA", "diphtheria", dose = 3, years = 1950:2000)
  expect_true(all(d3 <= d1 + 1e-9))
})

test_that("GBR and IRL diphtheria join WUENIC without a drop", {
  for (iso in c("GBR", "IRL")) {
    for (dose in c(1, 3)) {
      # to 1996: the 2025 release revises IRL DTP1 down by 14 points in 1997 (to equal DTP3)
      series <- pre1980_coverage(iso, "diphtheria", dose = dose, years = 1980:1996)
      expect_gte(min(diff(series)), -10, label = paste(iso, "dose", dose))
    }
  }
  expect_equal(unname(pre1980_coverage("IRL", "diphtheria", years = 1990)), 85, tolerance = 0.01)
})

test_that("Swedish pertussis coverage is zero while the vaccine was not given", {
  expect_true(all(pre1980_coverage("SWE", "pertussis", years = 1980:1995) == 0))
  expect_equal(unname(pre1980_coverage("SWE", "pertussis", years = 1985)), 0)
  expect_gt(pre1980_coverage("SWE", "pertussis", years = 1970), 50)
})

test_that("the packaged tables are documented", {
  expect_true(all(PREVAIL::vaccination_introduction_years$confidence %in% c("high", "medium")))
  expect_true(all(nzchar(PREVAIL::vaccination_introduction_years$source)))
  expect_true(all(nzchar(PREVAIL::vaccination_overrides$source)))
  expect_equal(nrow(PREVAIL::vaccination_pre1980_doc), 72)
  expect_false(any(is.na(PREVAIL::vaccination_pre1980_doc$introduction_year)))
})

test_that("each dose is back-filled from its own first reported year, capped by the dose before", {
  pv <- data.table::data.table(
    year = c(1980, 1990, 1992, 1993), dose_order = c(1, 1, 3, 3), vaccine = "DTP", vaccine_description = "DTPCV",
    coverage = c(60, 70, 50, 65)
  )
  # SVN: no documented diphtheria introduction year, so the doc's 1950 for high-income Europe
  out <- backfill_pre1980_coverage(pv, "diphtheria", "SVN", year_start = 1950)
  d1 <- out[out$dose_order == 1]
  d3 <- out[out$dose_order == 3]
  expect_equal(min(d3$year), 1950)
  expect_gt(max(d3$coverage[d3$year < 1980]), 0)
  early <- d3[d3$year < 1980]
  expect_true(all(early$coverage <= d1$coverage[match(early$year, d1$year)] + 1e-9))
  # doses first reported after 1995 (MCV2 from 2000) are not back-filled
  late <- data.table::data.table(year = 2000:2002, dose_order = 2, vaccine = "MCV", vaccine_description = "MCV2",
                                 coverage = 80)
  expect_equal(nrow(backfill_pre1980_coverage(late, "measles", "LVA", year_start = 1950)), 3)
})
