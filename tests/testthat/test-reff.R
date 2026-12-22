test_that("the effective reproduction number is R0 in a fully susceptible population", {
  set.seed(1)
  C <- matrix(runif(16), 4, 4)
  C <- PREVAIL:::normalise_contact_matrix(C)
  N <- c(100, 300, 50, 20)
  S <- cbind(N, 0, 0)
  expect_equal(effective_reproduction_number(S, N, protection = c(0, 0.85, 0.93), contact_matrix = C, R0 = 15), 15)
})

test_that("uniform immunity scales the reproduction number", {
  C <- PREVAIL:::normalise_contact_matrix(matrix(c(4, 1, 1, 1, 3, 1, 1, 1, 2), 3, 3))
  N <- c(100, 200, 300)
  expect_equal(effective_reproduction_number(cbind(0.2 * N), N, 0, C, 10), 2)
  # everyone vaccinated with protection m: susceptibility and infectiousness both fall by (1 - m)
  S <- cbind(0, N)
  expect_equal(effective_reproduction_number(S, N, c(0, 0.5), C, 12), 12 * 0.25)
})

test_that("it is the dominant eigenvalue of the next-generation matrix, not a mean of row sums", {
  C <- PREVAIL:::normalise_contact_matrix(matrix(c(10, 1, 1, 1), 2, 2))
  N <- c(100, 100)
  S <- cbind(c(100, 0))  # children all susceptible, adults all immune
  r <- effective_reproduction_number(S, N, 0, C, 10)
  expect_equal(r, 10 * C[1, 1])
  # the model's old Reff output was the unweighted mean of the age groups' row sums: sum(e_i * C[i, ]) / n_age
  expect_false(isTRUE(all.equal(r, 10 * mean(c(1, 0) * rowSums(C)))))
})

test_that("arrays with a risk dimension are accepted", {
  C <- matrix(0.5, 2, 2)
  S <- array(c(10, 20, 0, 0), dim = c(2, 2, 1))
  m <- array(c(0, 0, 0.9, 0.9), dim = c(2, 2, 1))
  expect_equal(effective_reproduction_number(S, c(10, 20), m, C, 4), 4)
  expect_error(effective_reproduction_number(S, c(10, 20, 30), m, C, 4))
})

test_that("immunity shares add up", {
  skip_if_slow()
  h <- cached_history("GBR", "measles", 15, transmission_history = "reported_cases_only")
  shares <- with(h$by_age, susceptible_unvaccinated + susceptible_vaccinated + immune_vaccine + immune_infection)
  expect_equal(shares, rep(1, nrow(h$by_age)), tolerance = 1e-8)
  expect_equal(h$by_age$susceptible, h$by_age$susceptible_unvaccinated + h$by_age$susceptible_vaccinated)
  expect_true(h$summary$reff > 0 && h$summary$reff < 15)
})

test_that("the model no longer has a Reff output", {
  sys <- dust2::dust_system_create(PREVAIL:::transmission_model(), cached_params("PSE", "measles", 15), n_particles = 1)
  expect_false("Reff" %in% names(dust2::dust_unpack_index(sys)))
})

test_that("maternal protection reduces the reproduction number through infants' susceptibility", {
  C <- PREVAIL:::normalise_contact_matrix(matrix(c(4, 1, 1, 1, 3, 1, 1, 1, 2), 3, 3))
  N <- c(100, 200, 300)
  expect_equal(effective_reproduction_number(cbind(N), N, 0, C, 10, maternal = 0.5), 5)
  expect_lt(effective_reproduction_number(cbind(N), N, 0, C, 10, maternal = c(0.5, 0, 0)), 10)
})

test_that("it matches a next-generation matrix built by hand, with protection squared and maternal protection once", {
  # two age groups, two vaccination strata (none, vaccinated), the rest of each group immune
  N <- c(100, 200)
  S <- cbind(c(40, 100), c(30, 50))
  protection <- c(0, 0.5)
  C <- matrix(c(2, 1, 1, 3), 2, 2)
  R0 <- 10
  maternal <- c(0.2, 0)

  # a vaccinated person is both less infectious and less easily infected, so protection enters as (1 - 0.5)^2 = 0.25;
  # maternal antibodies act once, on susceptibility, so they multiply by (1 - 0.2) = 0.8 in the youngest group only
  e1 <- (40 + 30 * 0.25) / 100 * 0.8   # 0.38
  e2 <- (100 + 50 * 0.25) / 200        # 0.5625
  expect_equal(c(e1, e2), c(0.38, 0.5625))

  # next-generation matrix M[i, j] = R0 * C[i, j] * e[j], and the dominant eigenvalue of a 2 x 2 matrix is
  # (trace + sqrt(trace^2 - 4 det)) / 2
  M <- R0 * matrix(c(C[1, 1] * e1, C[2, 1] * e1, C[1, 2] * e2, C[2, 2] * e2), 2, 2)
  tr <- M[1, 1] + M[2, 2]
  det <- M[1, 1] * M[2, 2] - M[1, 2] * M[2, 1]
  expected <- (tr + sqrt(tr^2 - 4 * det)) / 2

  expect_equal(effective_reproduction_number(S, N, protection, C, R0, maternal = maternal), expected, tolerance = 1e-12)

  # with the protection term not squared the answer would be different, so this pins the squared form
  e1_plain <- (40 + 30 * 0.5) / 100 * 0.8
  e2_plain <- (100 + 50 * 0.5) / 200
  Mp <- R0 * matrix(c(C[1, 1] * e1_plain, C[2, 1] * e1_plain, C[1, 2] * e2_plain, C[2, 2] * e2_plain), 2, 2)
  tr_p <- Mp[1, 1] + Mp[2, 2]
  plain <- (tr_p + sqrt(tr_p^2 - 4 * (Mp[1, 1] * Mp[2, 2] - Mp[1, 2] * Mp[2, 1]))) / 2
  expect_gt(abs(plain - expected), 0.1)
})
