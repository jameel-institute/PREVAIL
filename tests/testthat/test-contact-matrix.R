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
