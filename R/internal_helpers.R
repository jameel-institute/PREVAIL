#' Contact Matrix by Single Year of Age
#'
#' Expands a contact matrix in five-year bands (Prem et al.: the mean number of contacts a day a person in band `I`
#' makes with people in band `J`, bands 0-4 to 75-79) to single years of age, for the model's force of infection
#' \eqn{\lambda_i = \beta \sum_j C_{ij} I_j / N_j}.
#'
#' Age `a` takes band \eqn{\lfloor a / 5 \rfloor}, and every age from 75 the last band. (Up to 0.2.0.9000 each age took
#' the band whose label was nearest, so ages 0 to 7 took the 0-4 band.) Contacts of someone aged `i` with band `J`
#' are shared among its single years in proportion to their population, so \eqn{C_{ij} = M_{IJ} N_j / N_J}.
#' Reciprocity is imposed on the band totals, \eqn{N_I M_{IJ} = N_J M_{JI}} (the mean of the two directions), which
#' gives \eqn{N_i C_{ij} = N_j C_{ji}} at single years. The matrix is then divided by its dominant eigenvalue, so that
#' the next-generation matrix of a fully susceptible population, \eqn{\beta D C_{ij} N_i / N_j}, has dominant
#' eigenvalue \eqn{\beta D}: with \eqn{\beta = R_0 / D} the model reproduces `R0` (see
#' [effective_reproduction_number()]). Up to 0.2.0.9000 the matrix was forced to be symmetric and doubly stochastic,
#' which removes the differences in how many contacts each age makes.
#'
#' @param M Square matrix of contacts by band.
#' @param pop Population by single year of age (0 upwards), used for the split within bands and for reciprocity.
#' @param band_width Width of the bands in years. Default 5.
#'
#' @return A square matrix with one row and column per element of `pop`.
#' @keywords internal
contact_matrix_single_year <- function(M, pop, band_width = 5) {
  M <- as.matrix(M)
  n_band <- nrow(M)
  if (ncol(M) != n_band) stop("M must be square")
  pop <- as.numeric(pop)
  band <- pmin((seq_along(pop) - 1) %/% band_width, n_band - 1) + 1
  N_band <- vapply(seq_len(n_band), function(b) sum(pop[band == b]), numeric(1))
  M_rec <- reciprocal_contacts(M, N_band)
  in_band <- tabulate(band, n_band)
  share <- ifelse(N_band[band] > 0, pop / N_band[band], 1 / in_band[band])
  C <- sweep(M_rec[band, band, drop = FALSE], 2, share, "*")
  dimnames(C) <- list(seq_along(pop) - 1, seq_along(pop) - 1)
  normalise_contact_matrix(C)
}

#' Impose Reciprocity on a Contact Matrix
#'
#' Replaces the contacts of each pair of groups by the mean of the two directions, so that the total contacts between
#' them agree: \eqn{N_i C_{ij} = N_j C_{ji}}. Rows of empty groups are left as they are (nobody is in them).
#'
#' @param C Square matrix of contacts (row: the person making them).
#' @param pop Population of each group.
#' @return The reciprocal matrix.
#' @keywords internal
reciprocal_contacts <- function(C, pop) {
  C <- as.matrix(C)
  if (length(pop) != nrow(C) || nrow(C) != ncol(C)) stop("C must be square with one row per element of pop")
  total <- C * pop
  total <- (total + t(total)) / 2
  out <- total / ifelse(pop > 0, pop, 1)
  out[pop <= 0, ] <- C[pop <= 0, ]
  out
}

#' Scale a Contact Matrix to a Dominant Eigenvalue of 1
#'
#' @param C Square non-negative matrix.
#' @return `C` divided by its dominant eigenvalue.
#' @keywords internal
normalise_contact_matrix <- function(C) {
  if (any(C < 0)) stop("Contact matrix must be non-negative")
  rho <- max(Re(eigen(C, only.values = TRUE)$values))
  if (!is.finite(rho) || rho <= 0) stop("Contact matrix has no positive eigenvalue")
  C / rho
}



#' Generate a Sequence of Years from a Vector and Optional Start/End Bounds
#'
#' This helper function returns a sequence of years based on a full vector of years (`yrs`)
#' and optional start and end bounds. If either `start` or `end` is an empty string,
#' the minimum or maximum value in `yrs` is used, respectively.
#'
#' @param yrs A numeric vector of years from which to derive default start or end values.
#'
#' @param start A numeric or character value specifying the start year. If `""`, the minimum year in `yrs` is used.
#'
#' @param end A numeric or character value specifying the end year. If `""`, the maximum year in `yrs` is used.
#'
#' @return A numeric vector of consecutive years from `start` to `end` (inclusive).
#'
#' @keywords internal
get_years <- function(yrs, start, end) {
  start <- if (start == "") min(yrs, na.rm = TRUE) else as.numeric(start)
  end <- if (end == "") max(yrs, na.rm = TRUE) else as.numeric(end)
  start:end
}


#' Collapse Age Bins in a Matrix
#'
#' This function reduces the number of age bins in a matrix by aggregating adjacent columns (age groups)
#' into a specified number of broader bins. Each row is processed independently.
#'
#' @param mat A numeric matrix where rows represent observations (e.g., time points or locations)
#'   and columns represent age groups.
#'
#' @param n_bins An integer specifying the number of broader age bins to collapse into.
#'
#' @return A numeric matrix with the same number of rows as `mat` and `n_bins` columns,
#'   where each column represents the sum of values from grouped original age bins.
#'
#' @keywords internal
collapse_age_bins <- function(mat, n_bins) {
  go <- t(apply(mat, 1, function(row) {
    group_size <- ceiling(length(row) / n_bins)
    groups <- (seq_along(row) - 1) %/% group_size + 1
    tapply(row, groups, sum)
  }))
  if(n_bins == 1) t(go) else go
}

#' Split a Vector into Bins and Sum Each Bin
#'
#' This function divides a numeric vector into approximately equal-sized groups (bins),
#' then computes the sum of values within each bin.
#'
#' @param vec A numeric vector to be grouped and summed.
#'
#' @param n_bins An integer specifying the number of bins to split the vector into.
#'
#' @return A numeric vector of length `n_bins` (or fewer if `vec` has fewer elements),
#'   where each element is the sum of values in a bin.
#'
#' @keywords internal
split_and_sum <- function(vec, n_bins) {
  group_size <- ceiling(length(vec) / n_bins)
  groups <- (seq_along(vec) - 1) %/% group_size + 1
  tapply(vec, groups, sum)
}


#' Filter Routine Vaccination Schedule for a Country and Vaccine
#'
#' Filters a WHO vaccination schedule data frame to extract age-specific routine vaccination
#' rounds for a specific vaccine and country.
#'
#' The age of each dose is converted to years row by row (see [parse_schedule_age()]). In 0.1.0 the conversion was
#' not row-wise: every dose was given the median over the whole column, read in its own unit, so for example the
#' United Kingdom's first measles dose ("Y1") was placed in adulthood.
#'
#' @param vaccination_schedule A data frame of WHO vaccination schedules.
#' @param vaccination_type A character string to match against `vaccine_description`.
#' @param iso A 3-letter ISO country code.
#'
#' @return A filtered and arranged `data.frame` with an added `age_years` column. Rows whose age cannot be read are
#'   dropped.
#'
#' @importFrom dplyr filter mutate arrange case_when
#' @keywords internal
filter_vaccine_schedule <- function(vaccination_schedule, vaccination_type, iso) {
  vaccination_schedule %>%
    dplyr::filter(
      !is.na(age_administered),
      grepl(vaccination_type, vaccine_description, ignore.case = TRUE),
      iso3 == iso,
      target_pop_description != "Travellers",
      !grepl("ADULTS|CATCHUP_C", target_pop, ignore.case = TRUE),
      !grepl("contact", age_administered),
      vaccine_code != "TD_S"
    ) %>%
    dplyr::mutate(age_years = parse_schedule_age(age_administered)) %>%
    resolve_relative_schedule_ages() %>%
    dplyr::filter(!is.na(age_years)) %>%
    dplyr::arrange(age_years)
}

#' Convert Long-Format Data Frame to Multi-Dimensional Array
#'
#' This internal function converts a tidy data frame containing dimension columns and a `value` column
#' into a numeric array. Each row specifies the value for a particular position in the output array.
#'
#' @param df A data frame containing dimension columns named `dim1`, `dim2`, ..., and a `value` column.
#'
#' @return A numeric array with shape inferred from the maximum index in each dimension column.
#'
#' @keywords internal
df_to_array <- function(df) {
  dim_cols <- grep("^dim\\d+$", names(df), value = TRUE)
  dims <- vapply(dim_cols, function(col) as.integer(max(df[[col]])), integer(1))
  strides <- c(1L, cumprod(head(dims, -1L)))

  idx_matrix <- as.matrix(df %>% select(all_of(dim_cols)))
  lin_idx <- rowSums(sweep(idx_matrix - 1L, 2, strides, `*`)) + 1L

  arr <- array(0, dim = dims)
  arr[lin_idx] <- df$value
  arr
}



#' Generate a Long-Format Data Frame Representing a Multi-Dimensional Array
#'
#' This internal helper function creates a tidy data frame representing a multi-dimensional array
#' up to six dimensions. Each row corresponds to a unique combination of dimension indices.
#' Optionally, specific values can be overridden using the `updates` argument.
#'
#' @param dim1,dim2,dim3,dim4,dim5,dim6 Integers specifying the size of each dimension.
#'   Only `dim1` is required. Others may be `NULL`.
#' @param default_value Numeric. Default value to assign to each array element (default is 0).
#' @param updates Optional `data.frame` with columns `dim1`, `dim2`, ..., and `value` to override specific positions.
#'
#' @return A `data.frame` with columns `ID`, `dim1`, ..., and `value`, representing all array coordinates.
#'
#' @importFrom data.table setDT fifelse
#' @keywords internal
generate_array_df <- function(dim1, dim2 = NULL, dim3 = NULL, dim4 = NULL, dim5 = NULL, dim6 = NULL,
                              default_value = 0, updates = NULL) {

  dims <- list(dim1, dim2, dim3, dim4, dim5, dim6)
  dims <- dims[!vapply(dims, is.null, logical(1))]
  n_dims <- length(dims)

  index_grid <- do.call(expand.grid, lapply(dims, seq_len))
  names(index_grid) <- paste0("dim", seq_len(n_dims))
  index_grid$value <- default_value

  if (!is.null(updates) && nrow(updates) > 0) {
    key_cols <- paste0("dim", seq_len(n_dims))

    # Ensure both are data.tables
    data.table::setDT(index_grid)
    data.table::setDT(updates)

    # Coerce keys to integer using data.table idiom
    updates[, (key_cols) := lapply(.SD, as.integer), .SDcols = key_cols]
    index_grid[, (key_cols) := lapply(.SD, as.integer), .SDcols = key_cols]

    full_grid <- merge(index_grid, updates, by = key_cols, all.x = TRUE, suffixes = c("", ".update"))
    full_grid[, value := fifelse(!is.na(value.update), value.update, default_value)]
    full_grid[, value.update := NULL]

    index_grid <- full_grid
  } else {
    data.table::setDT(index_grid)
  }

  cbind(ID = seq_len(nrow(index_grid)), index_grid)
}



#' Convert Long-Format Updates into an Array
#'
#' This internal wrapper function generates a tidy grid using `generate_array_df()` and reshapes it into an array
#' using `df_to_array()`. It simplifies the pipeline for transforming partial long-format input into a structured array.
#'
#' @param ... Arguments passed to `generate_array_df()` (including `updates`, `dim1`, `dim2`, etc.).
#'
#' @return A multi-dimensional array constructed from the provided dimensions and update values.
#'
#' @keywords internal
array_from_df <- function(...) df_to_array(generate_array_df(...))


#' Resolve Schedule Ages Given Relative to an Earlier Dose
#'
#' Some schedule ages are intervals since the previous dose (for example `"+M1"`). Within a schedule year, product
#' and target population these are added to the age of the preceding round. If the preceding round has no age the
#' result is `NA`.
#'
#' @param schedule A schedule with `age_years` from [parse_schedule_age()] and columns `year`, `vaccine_code`,
#'   `target_pop` and `schedulerounds`.
#'
#' @return The schedule with relative ages replaced by absolute ages.
#' @keywords internal
resolve_relative_schedule_ages <- function(schedule) {
  schedule <- as.data.frame(schedule)
  relative <- grepl("^\\+", schedule$age_administered)
  schedule$age_years <- as.numeric(schedule$age_years)
  if (!any(relative)) return(schedule)
  key <- paste(schedule$year, schedule$vaccine_code, schedule$target_pop)
  for (k in unique(key[relative])) {
    idx <- which(key == k)
    idx <- idx[order(schedule$schedulerounds[idx])]
    previous <- NA_real_
    for (i in idx) {
      if (relative[i]) schedule$age_years[i] <- previous + schedule$age_years[i]
      previous <- schedule$age_years[i]
    }
  }
  schedule
}
