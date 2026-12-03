test_that("campaign coverage is doses over the population and includes VIMC's campaigns", {
  sia <- PREVAIL::VIMC_vaccination_sia
  expect_true(all(sia$coverage > 0 & sia$coverage <= 0.996))
  expect_setequal(unique(sia$source), c("wiise", "vimc", "literature"))

  # The countries VIMC models have their measles campaigns (Nigeria's 2005-2006 catch-up, China's 2010 campaign)
  measles <- sia[sia$disease == "measles", ]
  expect_true(all(c(2005, 2006) %in% measles$year[measles$area == "NGA"]))
  expect_true(2010 %in% measles$year[measles$area == "CHN"])

  # No country-year-age comes from two sources for one disease (China 2010 takes ages 0-4 from VIMC and 5-14 from the
  # literature; campaigns in one year combine by age with the maximum)
  key <- unique(sia[, c("area", "disease", "year", "age", "source")])
  expect_false(anyDuplicated(key[, c("area", "disease", "year", "age")]) > 0)
})

test_that("rubella campaign rows from the EPI50 export are doses, not fully vaccinated persons", {
  # data-raw is not in the built package, so this runs from the source tree only
  path <- test_path("../../data-raw/epi50_sia_fvps.csv")
  skip_if_not(file.exists(path))
  sia <- PREVAIL::VIMC_vaccination_sia
  fvps <- utils::read.csv(path)
  row <- fvps[fvps$vaccine == "rubella" & fvps$coverage < 0.4, ][1, ]
  new <- sia[sia$area == row$area & sia$year == row$year & sia$age == row$age & sia$disease == "rubella", ]
  # rubella needs two doses for a fully vaccinated person in EPI50
  expect_equal(new$coverage, 2 * row$coverage)
})

test_that("measles campaigns are built from the WIISE file with recovered rows and no whole-population age 0", {
  sia <- PREVAIL::VIMC_vaccination_sia
  measles <- sia[sia$disease == "measles", ]
  # Peru 1997 and Nicaragua 1998 were dropped as VIMC overlaps, but VIMC has no measles campaign in those years
  expect_true(1997 %in% measles$year[measles$area == "PER"])
  expect_true(1998 %in% measles$year[measles$area == "NIC"])
  # Campaigns with only a reported coverage: Argentina's 1998 follow-up at 98% of ages 2 to 5
  arg <- measles[measles$area == "ARG" & measles$year == 1998, ]
  expect_equal(range(arg$age), c(2, 5))
  expect_equal(unique(arg$coverage), 0.98)
})

test_that("diphtheria and pertussis campaigns have parsed ages and persons reached", {
  sia <- PREVAIL::VIMC_vaccination_sia
  dip <- sia[sia$disease == "dip", ]
  # Thailand's 2015 Td campaign has no age group: not a whole-population campaign on age 0
  tha <- dip[dip$area == "THA" & dip$year == 2015, ]
  expect_false(0 %in% tha$age)
  expect_true(all(tha$coverage < 0.996))
  # Albania 2003: three rounds of DT at 1663 doses for ages 5-14 are 1663 persons reached
  alb <- dip[dip$area == "ALB" & dip$year == 2003 & dip$age %in% 5:14, ]
  pop <- PREVAIL::UN_WPP_population_total
  pop <- unlist(pop[pop$iso3 == "ALB" & pop$year == 2003, paste0("x", 5:14)]) * 1000
  expect_equal(sum(alb$coverage * pop), 1663, tolerance = 0.01)
  # Infant-only doses are routine intensification and dropped (Madagascar 2008 DTP, ages 0-11 months)
  expect_false(2008 %in% sia$year[sia$area == "MDG" & sia$disease == "dip"])
  # Pertussis comes from the same campaigns as diphtheria where the vaccine holds a pertussis component
  expect_true(all(c("dip", "per") %in% unique(sia$disease)))
  # The Russian adult Td campaigns of the 1990s come from the literature
  rus <- dip[dip$area == "RUS" & dip$year == 1993, ]
  expect_equal(unique(rus$source), "literature")
  expect_equal(range(rus$age), c(15, 60))
  # China's 2010 national measles campaign reached ages 8 months to 14 years (103 million doses): VIMC's ages 0-4
  # plus the literature's ages 5-14
  chn <- sia[sia$area == "CHN" & sia$year == 2010 & sia$disease == "measles", ]
  expect_equal(sort(chn$age), 0:14)
  expect_equal(unique(chn$source[chn$age >= 5]), "literature")
  pop <- PREVAIL::UN_WPP_population_total
  pop <- unlist(pop[pop$iso3 == "CHN" & pop$year == 2010, paste0("x", 0:14)]) * 1000
  expect_equal(sum(chn$coverage[order(chn$age)] * pop) / 1e6, 103, tolerance = 0.01)
})

test_that("the 2026 literature measles campaigns are in with their ages", {
  sia <- PREVAIL::VIMC_vaccination_sia
  sia <- sia[sia$disease == "measles", ]
  ages_of <- function(iso, year) sort(sia$age[sia$area == iso & sia$year == year])
  # Great Britain's November 1994 school campaign: ages 5-16 at 92%, replacing WIISE's ages 5-14
  gbr <- sia[sia$area == "GBR" & sia$year == 1994, ]
  expect_equal(sort(gbr$age), 5:16)
  expect_equal(unique(gbr$coverage), 0.92)
  expect_equal(unique(gbr$source), "literature")
  expect_equal(ages_of("DNK", 1987), 2:13)
  expect_equal(sia$coverage[sia$area == "DNK" & sia$year == 1987 & sia$age %in% c(2, 4, 13)], c(0.79, 0.68, 0.24))
  for (y in 1987:1989) expect_equal(ages_of("NLD", y), 4)
  for (y in 1982:1992) expect_equal(ages_of("SWE", y), 12)
  # catch-up first doses when MMR started: Finland at 6 (1982-86), Norway at 12 (1983-93)
  for (y in 1982:1986) expect_equal(ages_of("FIN", y), 6)
  for (y in 1983:1993) expect_equal(ages_of("NOR", y), 12)
  expect_length(ages_of("FIN", 1987), 0)
  expect_length(ages_of("NOR", 1994), 0)
  expect_length(ages_of("DNK", 1988), 0)
  expect_equal(ages_of("CAN", 1996), 5:17)
  expect_equal(ages_of("SGP", 1997), 12:18)
  for (y in 2008:2012) expect_equal(ages_of("JPN", y), c(12, 17))
  expect_equal(ages_of("TUR", 2003), 6:14)
  expect_equal(ages_of("TUR", 2004), 1:5)
  # left out as negligible
  expect_length(ages_of("ITA", 2004), 0)
  expect_length(ages_of("GBR", 2013), 0)
})
