test_that("single years take the band floor(a / 5), 75+ the last", {
  set.seed(1)
  M <- matrix(runif(16^2), 16, 16)
  pop <- rep(1000, 101)
  C <- PREVAIL:::contact_matrix_single_year(M, pop)
  # ages in the same band have the same contacts; ages 5-7 used to take the 0-4 band
  expect_equal(C[6, ], C[10, ])
  expect_equal(C[8, ], C[10, ])
  expect_false(isTRUE(all.equal(C[5, ], C[6, ])))
  expect_equal(C[76, ], C[101, ])
  expect_false(isTRUE(all.equal(C[75, ], C[76, ])))
  # contacts with a band are shared among its single years by population: 5 ages in 0-4, 26 in 75+
  expect_equal(sum(C[1, 1:5]) / C[1, 1], 5)
  expect_equal(sum(C[1, 76:101]) / C[1, 76], 26)
})

test_that("the model's contact matrix is reciprocal and beta = R0 / D reproduces R0", {
  p <- custom_data_process_wrapper("GBR", "measles", R0 = 15, year_end = 2000, aggregate_age = FALSE,
                                   transmission_history = "reported_cases_only")
  C <- p$contact_matrix
  N <- p$history$contact_population
  expect_false(is.null(N))
  # reciprocity to rounding: N_i C_ij = N_j C_ji
  total <- C * N
  expect_lt(max(abs(total - t(total))) / max(total), 1e-10)
  # R0 from the next-generation matrix of a fully susceptible population
  D <- 8
  K <- (15 / D) * D * sweep(C * N, 2, N, "/")
  expect_equal(max(Re(eigen(K, only.values = TRUE)$values)), 15)
  expect_equal(effective_reproduction_number(cbind(N), N, 0, C, 15), 15)
  # contacts are not forced to be the same for every age: children make more than the elderly
  expect_gt(sum(C[11, ]), 2 * sum(C[81, ]))
})

test_that("the aggregated contact matrix is reciprocal and reproduces R0", {
  p <- custom_data_process_wrapper("GBR", "measles", R0 = 15, year_end = 2000,
                                   transmission_history = "reported_cases_only")
  C <- p$contact_matrix
  expect_equal(max(Re(eigen(C, only.values = TRUE)$values)), 1)
  N <- rowSums(matrix(p$S0, nrow = p$n_age))
  expect_equal(effective_reproduction_number(cbind(N), N, 0, C, 15), 15)
})

test_that("every bank country gets a contact matrix, Prem 2021 where it has one", {
  bank <- c("ARG", "ARM", "AUS", "AUT", "BEL", "BOL", "BRA", "BTN", "CAF", "CAN", "CHE", "CHN", "CMR", "COD", "COL",
            "CZE", "DEU", "DNK", "ERI", "ESP", "EST", "ETH", "FIN", "FRA", "GBR", "GEO", "GMB", "GRC", "GUY", "HRV",
            "HTI", "HUN", "IDN", "IND", "IRL", "IRN", "ISR", "ITA", "JOR", "JPN", "KEN", "KGZ", "KHM", "KOR", "LAO",
            "LBY", "LKA", "LTU", "LUX", "LVA", "MDG", "MEX", "MNG", "MOZ", "MWI", "MYS", "NAM", "NER", "NGA", "NIC",
            "NIU", "NLD", "NOR", "OMN", "PAK", "PER", "POL", "PRT", "ROU", "RUS", "RWA", "SAU", "SDN", "SGP", "SLB",
            "SRB", "SVK", "SVN", "SWE", "THA", "TJK", "TLS", "TON", "TUR", "UGA", "USA", "VNM", "WSM", "YEM", "ZAF",
            "ZMB")
  expect_true(all(bank %in% names(contact_matricies)))
  for (i in bank) {
    m <- contact_matricies[[i]]
    expect_equal(dim(m), c(16, 16), info = i)
    expect_true(all(is.finite(m)) && all(m >= 0) && sum(m) > 0, info = i)
  }
  src <- as.data.frame(contact_matrix_sources)
  fallback <- src$iso3[src$iso3 %in% bank & src$source != "Prem 2021"]
  expect_setequal(fallback, c("AUS", "HTI", "JPN", "NIU"))
  expect_true(all(grepl("WPR HIC", src$source[src$iso3 %in% c("AUS", "JPN", "NIU")])))
})
