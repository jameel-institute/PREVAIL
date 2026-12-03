# Extends the UN WPP demographic tables (UN_WPP_population_total, UN_WPP_population_female, UN_WPP_fertility,
# UN_WPP_mortality, UN_WPP_migration) from the 2024 estimates, which end in 2023, through 2030 with the WPP 2024
# medium-variant projections, so that runs to 2026 and later projections do not carry 2023 forward.
# Run from the package root: source("data-raw/WPP_projections.R")
# Input: data-raw/wpp2024_projections_2024_2030.csv.gz, extracted from the WPP 2024 CSV files by
# data-raw/wpp2024_projections.py (same units as the tables: population and deaths in thousands, fertility in births
# per 1,000 women, migration in net migrants per 1,000 population).
proj <- read.csv(gzfile("data-raw/wpp2024_projections_2024_2030.csv.gz"), stringsAsFactors = FALSE)
last_estimate <- 2023

extend <- function(name, table, cols) {
  old <- as.data.frame(get(name, envir = asNamespace("PREVAIL")))
  old <- old[old$year <= last_estimate, ]
  p <- proj[proj$table == table, ]
  if (identical(cols, "migration_rate_1000")) {
    wide <- data.frame(iso3 = p$iso3, year = p$year, migration_rate_1000 = p$value)
  } else {
    p$col <- paste0("x", p$age)
    wide <- stats::reshape(p[, c("iso3", "year", "col", "value")], idvar = c("iso3", "year"), timevar = "col",
                           direction = "wide")
    names(wide) <- sub("^value\\.", "", names(wide))
    wide <- wide[, c("iso3", "year", cols)]
  }
  wide <- wide[wide$iso3 %in% old$iso3, ]
  wide$area <- old$area[match(wide$iso3, old$iso3)]
  out <- rbind(old, wide[, names(old)])
  out <- out[order(out$iso3, out$year), ]
  rownames(out) <- NULL
  stopifnot(!anyNA(out[, cols]), all(table(out$iso3) == length(unique(out$year))))
  out
}

UN_WPP_population_total <- extend("UN_WPP_population_total", "population_total", paste0("x", 0:100))
UN_WPP_population_female <- extend("UN_WPP_population_female", "population_female", paste0("x", 0:100))
UN_WPP_mortality <- extend("UN_WPP_mortality", "mortality", paste0("x", 0:100))
UN_WPP_fertility <- extend("UN_WPP_fertility", "fertility", paste0("x", 15:49))
UN_WPP_migration <- extend("UN_WPP_migration", "migration", "migration_rate_1000")

for (name in c("UN_WPP_population_total", "UN_WPP_population_female", "UN_WPP_mortality", "UN_WPP_fertility",
               "UN_WPP_migration")) {
  save(list = name, file = file.path("data", paste0(name, ".rda")), compress = "xz")
}
