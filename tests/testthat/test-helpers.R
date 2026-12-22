test_that("age break strings become age group labels", {
  expect_equal(age_breaks_to_labels("0;5;10;Inf"), c("0–4", "5–9", "10+"))
  expect_equal(age_breaks_to_labels("0;1;2"), c("0–0", "1–1"))
  expect_error(age_breaks_to_labels("0"), "semicolon-separated")
  expect_error(age_breaks_to_labels("0;five;Inf"), "semicolon-separated")
})

test_that("countries are given a WHO region, with a warning for codes that are not known", {
  expect_equal(get_WHO_region(c("KEN", "FRA", "IND", "BRA", "PAK", "JPN")), c("AFR", "EUR", "SEAR", "AMR", "EMR", "WPR"))
  expect_warning(out <- get_WHO_region(c("KEN", "XYZ")), "XYZ")
  expect_equal(out, c("AFR", NA))
})

test_that("countries are given a World Bank income group as an ordered factor", {
  out <- get_income_group(c("FRA", "BRA", "IND", "COD"))
  expect_s3_class(out, "ordered")
  expect_equal(levels(out), c("HIC", "UMIC", "LMIC", "LIC"))
  expect_equal(as.character(out), c("HIC", "UMIC", "LMIC", "LIC"))
  expect_warning(out <- get_income_group("XXX"), "XXX")
  expect_true(is.na(out))
})

test_that("aggregating a contact matrix gives reciprocal contacts and a dominant eigenvalue of one", {
  mat <- matrix(c(4, 2, 1, 1,
                  2, 3, 1, 1,
                  1, 1, 2, 1,
                  1, 1, 1, 2), 4, 4, byrow = TRUE)
  # single years of age 0 to 3, 100 people in each, at one time
  pop <- data.frame(time = 1, age = 1:4, value = 100)
  agg <- aggregate_contact_matrix(mat, c(0, 2, Inf), pop)
  expect_equal(dim(agg), c(2, 2))
  # the model's beta = R0 / D reproduces R0 only if the dominant eigenvalue is 1
  expect_equal(max(Re(eigen(agg, only.values = TRUE)$values)), 1, tolerance = 1e-10)
  # equal group sizes, so reciprocity N_G C_GH = N_H C_HG means the matrix is symmetric
  expect_equal(agg[1, 2], agg[2, 1], tolerance = 1e-10)
  # an unequal population breaks the symmetry but keeps the eigenvalue
  pop$value <- c(300, 300, 50, 50)
  agg2 <- aggregate_contact_matrix(mat, c(0, 2, Inf), pop)
  expect_equal(600 * agg2[1, 2], 100 * agg2[2, 1], tolerance = 1e-10)
  expect_equal(max(Re(eigen(agg2, only.values = TRUE)$values)), 1, tolerance = 1e-10)
})
