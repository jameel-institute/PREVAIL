test_that("demographic inputs cover 1950-2030 for every bank country, with no step from 2023 to 2024", {
  bank <- c("ARG", "ARM", "AUS", "AUT", "BEL", "BOL", "BRA", "BTN", "CAF", "CAN", "CHE", "CHN", "CMR", "COD", "COL",
            "CZE", "DEU", "DNK", "ERI", "ESP", "EST", "ETH", "FIN", "FRA", "GBR", "GEO", "GMB", "GRC", "GUY", "HRV",
            "HTI", "HUN", "IDN", "IND", "IRL", "IRN", "ISR", "ITA", "JOR", "JPN", "KEN", "KGZ", "KHM", "KOR", "LAO",
            "LBY", "LKA", "LTU", "LUX", "LVA", "MDG", "MEX", "MNG", "MOZ", "MWI", "MYS", "NAM", "NER", "NGA", "NIC",
            "NIU", "NLD", "NOR", "OMN", "PAK", "PER", "POL", "PRT", "ROU", "RUS", "RWA", "SAU", "SDN", "SGP", "SLB",
            "SRB", "SVK", "SVN", "SWE", "THA", "TJK", "TLS", "TON", "TUR", "UGA", "USA", "VNM", "WSM", "YEM", "ZAF",
            "ZMB")
  tables <- list(population = UN_WPP_population_total, female = UN_WPP_population_female,
                 mortality = UN_WPP_mortality, fertility = UN_WPP_fertility, migration = UN_WPP_migration)
  for (nm in names(tables)) {
    d <- as.data.frame(tables[[nm]])
    for (i in bank) expect_setequal(d$year[d$iso3 == i], 1950:2030)
    expect_false(anyNA(d[d$iso3 %in% bank, setdiff(names(d), "area")]), info = nm)
  }
  total <- function(d, i, y) {
    d <- as.data.frame(d)
    sum(d[d$iso3 == i & d$year == y, grep("^x", names(d))])
  }
  for (i in bank) {
    pop <- vapply(2022:2024, function(y) total(UN_WPP_population_total, i, y), 1)
    growth <- diff(log(pop))
    expect_lt(abs(growth[2] - growth[1]), 0.03, label = i)
    expect_equal(total(UN_WPP_mortality, i, 2024) / total(UN_WPP_mortality, i, 2023), 1, tolerance = 0.1, label = i)
    expect_equal(total(UN_WPP_fertility, i, 2024) / total(UN_WPP_fertility, i, 2023), 1, tolerance = 0.1, label = i)
  }
})
