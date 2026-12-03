#' aggregate_contact_matrix
#'
#' Aggregate and Rescale a Square Contact Matrix
#'
#' Aggregates a square contact matrix (contacts a day of a person in row group with people of each column group)
#' to custom age groups: each group's contacts are the population-weighted mean over its rows, summed over the
#' columns of the other group.
#'
#' @param mat A square numeric matrix of contacts (e.g., 101 x 101 for ages 0-100).
#' @param age_breaks Numeric vector of lower age boundaries for groups (e.g., \code{c(0, 5, 10, ..., Inf)}).
#' @param population A data frame with columns \code{time}, \code{age} (integer, 1-based), and \code{value} (population count).
#' @param symmetric Logical; if \code{TRUE}, enforces reciprocity between age groups (default: \code{TRUE}).
#'
#' @details
#' The population weights are the mean population of each single year of age over time. With `symmetric = TRUE` the
#' contacts are made reciprocal, \eqn{N_G C_{GH} = N_H C_{HG}}, and the matrix is scaled to a dominant eigenvalue of
#' 1, so that the model's \eqn{\beta = R_0 / D} reproduces `R0` (see [contact_matrix_single_year()]). Up to
#' 0.2.0.9000 the result was made doubly stochastic instead.
#'
#' @return A square numeric matrix of dimension \code{length(age_breaks) - 1}.
#'
#' @importFrom dplyr group_by summarise pull
#' @importFrom magrittr %>%
#'
#' @export

aggregate_contact_matrix <- function(mat, age_breaks, population, symmetric = TRUE) {

  # Step 1: Compute average population per age over time
  pop_by_age <- population %>%
    dplyr::group_by(age) %>%
    dplyr::summarise(weight = mean(value, na.rm = TRUE), .groups = "drop")

  # Step 2: Map ages to age groups
  if (!is.infinite(tail(age_breaks, 1))) {
    age_breaks[length(age_breaks)] <- Inf
  }
  pop_by_age$group <- cut(pop_by_age$age - 1, breaks = age_breaks, labels = FALSE, right = FALSE)

  # Step 3: Aggregate contact matrix using weighted means
  age_index <- cut(seq_len(nrow(mat)) - 1, breaks = age_breaks, labels = FALSE, right = FALSE)
  n_groups <- max(age_index)
  agg_mat <- matrix(0, nrow = n_groups, ncol = n_groups)

  for (i in seq_len(n_groups)) {
    for (j in seq_len(n_groups)) {
      rows <- which(age_index == i)
      cols <- which(age_index == j)

      pop_weights <- pop_by_age$weight[match(rows, pop_by_age$age)]
      pop_weights <- pop_weights / sum(pop_weights, na.rm = TRUE)
      sub_mat <- mat[rows, cols, drop = FALSE]

      # Weighted average over rows
      agg_mat[i, j] <- sum(pop_weights %*% sub_mat, na.rm = TRUE)
    }
  }

  # Step 4: reciprocity (total contacts between two groups agree), then a dominant eigenvalue of 1, as for single
  # years (see contact_matrix_single_year())
  if (symmetric) {
    group_weights <- pop_by_age %>%
      dplyr::group_by(group) %>%
      dplyr::summarise(pop = sum(weight, na.rm = TRUE), .groups = "drop") %>%
      dplyr::pull(pop)
    agg_mat <- reciprocal_contacts(agg_mat, group_weights)
  }
  agg_mat <- normalise_contact_matrix(agg_mat)

  return(agg_mat)
}
