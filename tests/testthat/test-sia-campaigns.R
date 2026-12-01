test_that("campaign coverage is doses over the population and includes VIMC's campaigns", {
  sia <- PREVAIL::VIMC_vaccination_sia
  expect_true(all(sia$coverage > 0 & sia$coverage <= 0.996))
  expect_setequal(unique(sia$source), c("wiise", "vimc"))

  # The countries VIMC models have their measles campaigns (Nigeria's 2005-2006 catch-up, China's 2010 campaign)
  measles <- sia[sia$disease == "measles", ]
  expect_true(all(c(2005, 2006) %in% measles$year[measles$area == "NGA"]))
  expect_true(2010 %in% measles$year[measles$area == "CHN"])

  # No country-year comes from both sources for one disease
  key <- unique(sia[, c("area", "disease", "year", "source")])
  expect_false(anyDuplicated(key[, c("area", "disease", "year")]) > 0)
})

test_that("WIISE campaign rows are doses, not fully vaccinated persons", {
  # data-raw is not in the built package, so this runs from the source tree only
  path <- test_path("../../data-raw/epi50_sia_fvps.csv")
  skip_if_not(file.exists(path))
  sia <- PREVAIL::VIMC_vaccination_sia
  fvps <- utils::read.csv(path)
  row <- fvps[fvps$vaccine == "measles" & fvps$coverage < 0.4, ][1, ]
  new <- sia[sia$area == row$area & sia$year == row$year & sia$age == row$age & sia$disease == "measles", ]
  # measles needs two doses for a fully vaccinated person in EPI50
  expect_equal(new$coverage, 2 * row$coverage)
})
