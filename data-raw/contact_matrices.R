# Builds contact_matricies and contact_matrix_sources: contacts a day by five-year band (0-4 to 75+) for each country.
# Run from the package root: source("data-raw/contact_matrices.R")
#
# Inputs:
# - data-raw/prem2021_contact_all.rdata: Prem et al. 2021, PLoS Comput Biol 17:e1009098, all locations ("contact_all",
#   177 countries), from github.com/kieshaprem/synthetic-contact-matrices, output/syntheticmatrices, commit 7fcb698.
# - the previous contact_matricies (Prem et al. 2017, 152 countries), built by inst/extdata/data-raw/read_raw_data_clean.R.
#
# Each country takes its Prem 2021 matrix, else its Prem 2017 matrix, else the mean of the Prem 2021 matrices of
# countries in its WHO region and World Bank income group (else its region, else all of them).
load_all_quiet <- function() suppressMessages(pkgload::load_all(quiet = TRUE))
load_all_quiet()
e <- new.env()
load("data-raw/prem2021_contact_all.rdata", envir = e)
p21 <- lapply(e$contact_all, function(m) unname(as.matrix(m)))
p17 <- lapply(PREVAIL::contact_matricies, function(m) unname(as.matrix(m)))

countries <- sort(unique(c(as.data.frame(PREVAIL::UN_WPP_population_total)$iso3, names(p21), names(p17))))
group <- do.call(rbind, lapply(countries, function(i) {
  g <- PREVAIL:::country_region_income(i)
  data.frame(iso3 = i, region = g$region[1], income = g$income[1], stringsAsFactors = FALSE)
}))
mean_of <- function(isos) Reduce(`+`, p21[isos]) / length(isos)

contact_matricies <- list()
sources <- list()
for (i in countries) {
  g <- group[group$iso3 == i, ]
  if (i %in% names(p21)) {
    m <- p21[[i]]; src <- "Prem 2021"
  } else if (i %in% names(p17)) {
    m <- p17[[i]]; src <- "Prem 2017"
  } else {
    same <- intersect(group$iso3[group$region %in% g$region & group$income %in% g$income & !is.na(g$region)], names(p21))
    if (length(same)) {
      src <- paste0("mean of Prem 2021, ", g$region, " ", g$income, " (", length(same), " countries)")
    } else {
      same <- intersect(group$iso3[group$region %in% g$region & !is.na(g$region)], names(p21))
      src <- if (length(same)) paste0("mean of Prem 2021, ", g$region, " (", length(same), " countries)") else {
        same <- names(p21)
        "mean of all Prem 2021"
      }
    }
    m <- mean_of(same)
  }
  contact_matricies[[i]] <- m
  sources[[i]] <- data.frame(iso3 = i, source = src, stringsAsFactors = FALSE)
}
contact_matrix_sources <- do.call(rbind, sources)
rownames(contact_matrix_sources) <- NULL

save(contact_matricies, file = "data/contact_matricies.rda", compress = "xz")
save(contact_matrix_sources, file = "data/contact_matrix_sources.rda", compress = "xz")
