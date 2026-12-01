#' Documented Coverage Overrides From 1980
#'
#' Replaces WUENIC coverage of a dose with a documented antigen-specific series where WUENIC does not measure the
#' antigen being modelled. The rows come from [vaccination_overrides]: values are interpolated linearly between the
#' anchor years and used from the first anchor year to `override_to`. Where the override raises coverage, WUENIC takes
#' over from the first year it reaches the override (they have met); where it lowers coverage (no vaccine given),
#' WUENIC takes over only at `override_to`.
#'
#' @param processed_vaccination Routine coverage (percent) with columns `year`, `dose_order` and `coverage`.
#' @param overrides Table like [vaccination_overrides].
#' @param disease Disease name (lowercase).
#' @param iso 3-letter ISO country code.
#'
#' @return `processed_vaccination` with the overridden rows replaced.
#' @keywords internal
apply_coverage_overrides <- function(processed_vaccination, overrides, disease, iso) {
  ov <- overrides[overrides$iso3 == iso & overrides$disease == tolower(disease), , drop = FALSE]
  if (nrow(ov) == 0 || nrow(processed_vaccination) == 0) return(processed_vaccination)
  pv <- data.table::as.data.table(processed_vaccination)

  for (d in unique(ov$dose_order)) {
    o <- ov[ov$dose_order == d, , drop = FALSE]
    o <- o[order(o$year), ]
    years <- o$year[1]:o$override_to[1]
    values <- stats::approx(o$year, o$coverage_percent, xout = years, rule = 2)$y

    dose_rows <- pv[!is.na(pv$dose_order) & pv$dose_order == d]
    if (nrow(dose_rows) == 0) next
    observed <- tapply(dose_rows$coverage, dose_rows$year, max)
    observed <- as.numeric(observed[as.character(years)])
    start <- if (is.na(observed[1])) values[1] else observed[1]
    met <- if (values[1] > start) {
      which(!is.na(observed) & observed >= values)
    } else {
      integer(0)
    }
    if (length(met) > 0) {
      keep <- seq_len(min(met) - 1)
      years <- years[keep]
      values <- values[keep]
    }
    if (length(years) == 0) next

    template <- dose_rows[order(dose_rows$year)][1]
    new_rows <- data.table::rbindlist(lapply(seq_along(years), function(i) {
      row <- data.table::copy(template)
      row$year <- years[i]
      row$coverage <- values[i]
      row
    }))
    pv <- pv[!(!is.na(pv$dose_order) & pv$dose_order == d & pv$year %in% years)]
    pv <- data.table::rbindlist(list(new_rows, pv), use.names = TRUE, fill = TRUE)
  }
  pv[order(pv$year)]
}

#' Parent, Predecessor or Neighbour Country Used as a Proxy
#'
#' @param iso 3-letter ISO country code.
#' @param proxies Table like [vaccination_country_proxies].
#' @return The proxy's ISO code, or `NA` if the country has none.
#' @keywords internal
country_proxy <- function(iso, proxies = PREVAIL::vaccination_country_proxies) {
  p <- proxies$proxy_iso3[proxies$iso3 == iso]
  if (length(p)) p[1] else NA_character_
}

#' WHO Region and Income Group of a Country
#'
#' The WHO region from [get_WHO_region()] and the World Bank income group from [get_income_group()]. A country with
#' neither (territories, and the Cook Islands and Niue, which the World Bank does not classify) takes the missing one
#' from its parent, predecessor or neighbour in [vaccination_country_proxies].
#'
#' @param iso 3-letter ISO country code.
#' @param proxies Table like [vaccination_country_proxies].
#' @return A list with `region` (for example `"EUR"`) and `income` (`"HIC"`, `"UMIC"`, `"LMIC"` or `"LIC"`), either
#'   `NA` if neither the country nor its proxy has one.
#' @keywords internal
country_region_income <- function(iso, proxies = PREVAIL::vaccination_country_proxies) {
  region <- suppressWarnings(get_WHO_region(iso))
  income <- suppressWarnings(as.character(get_income_group(iso)))
  proxy <- country_proxy(iso, proxies)
  if (!is.na(proxy)) {
    if (is.na(region)) region <- suppressWarnings(get_WHO_region(proxy))
    if (is.na(income)) income <- suppressWarnings(as.character(get_income_group(proxy)))
  }
  list(region = region, income = income)
}

#' Introduction Year, 1970 Coverage and Starting Coverage for a Country
#'
#' Looks up the method doc row for the country's WHO region and income group (see [country_region_income()]), and
#' replaces its introduction year with a documented country year where there is one. For diphtheria and pertussis
#' a doc introduction year after `epi_start` (1974, when the Expanded Programme on Immunization began with DTP among
#' its first vaccines) is moved to `epi_start`, so that coverage rises over at least six years before a 1980 first
#' report, as in EPI50 (Shattock et al. Lancet 2024;403:2307-16), rather than from 0 to 70-90\% in two years
#' (Malaysia, Fiji, Sri Lanka, Tonga, Tuvalu, whose doc year is 1977-78).
#'
#' @param disease Disease name (lowercase).
#' @param iso 3-letter ISO country code.
#' @param doc Table like [vaccination_pre1980_doc].
#' @param introduction_years Table like [vaccination_introduction_years].
#' @param proxies Table like [vaccination_country_proxies].
#' @param epi_start Latest doc introduction year for diphtheria and pertussis.
#'
#' @return A list with `introduction_year`, `coverage_1970` and `starting_coverage` (percent),
#'   `fell_before_first_report`, and `later_doses`, the documented introduction years of later doses named by dose
#'   (MCV2), or `NULL` if the country has no WHO region or income group or the doc has no row for it.
#' @keywords internal
pre1980_assumptions <- function(disease, iso, doc, introduction_years,
                                proxies = PREVAIL::vaccination_country_proxies, epi_start = 1974) {
  income_names <- c("Low Income" = "LIC", "Lower-Middle Income" = "LMIC", "Upper-Middle Income" = "UMIC",
                    "High Income" = "HIC")
  group <- country_region_income(iso, proxies)
  if (is.na(group$region) || is.na(group$income)) return(NULL)
  row <- doc[doc$disease == tolower(disease) &
               doc$who_region == paste0(group$region, "O") &
               income_names[doc$income_group] %in% group$income, , drop = FALSE]
  if (nrow(row) == 0 || is.na(row$introduction_year[1])) return(NULL)
  row <- row[1, ]
  intro <- row$introduction_year
  # DTP was one of the first vaccines of the Expanded Programme on Immunization (1974), and EPI50 ramps coverage from
  # zero in 1974 to the 1980 value (Shattock et al. 2024); a later doc year gives two-year ramps from 0 to 70-90%
  if (tolower(disease) %in% c("diphtheria", "pertussis")) intro <- min(intro, epi_start)
  out <- list(introduction_year = intro, coverage_1970 = row$coverage_1970_percent,
              starting_coverage = row$starting_coverage_percent, source = "doc")
  country <- introduction_years[introduction_years$iso3 == iso & introduction_years$disease == tolower(disease) &
                                  introduction_years$confidence %in% c("high", "medium"), , drop = FALSE]
  dose <- if ("dose" %in% names(country)) country$dose else rep(1, nrow(country))
  later <- country[dose >= 2, , drop = FALSE]
  out$later_doses <- tapply(later$introduction_year, dose[dose >= 2], min)
  country <- country[dose == 1, , drop = FALSE]
  if (nrow(country) > 0) {
    out$introduction_year <- min(country$introduction_year)
    out$source <- "country"
  }
  out$fell_before_first_report <- isTRUE(any(country$fell_before_first_report))
  out
}

#' Back-fill Routine Coverage Before the First WUENIC Year
#'
#' Adds pre-1980 rows to routine coverage, dose by dose, from each dose's own first reported year. The ramp is linear
#' in three points: coverage 0 at the introduction year, the method doc's 1970 coverage, then the dose's first
#' reported value at its first reported year. The 1970 value is capped at the first reported value, so that the ramp
#' does not rise and then fall, except where a fall is documented (pertussis in Great Britain, Ireland, Sweden and
#' West Germany after the 1970s vaccine scares, `fell_before_first_report` in [vaccination_introduction_years]). The
#' introduction year is the doc's for the country's WHO region and
#' income group, or a documented country year ([vaccination_introduction_years]). If the doc has no 1970 value or
#' introduction is in 1970 or later, coverage ramps from 0 at introduction straight to the first reported value.
#'
#' A ramp from an introduction year before `year_start` (1950) starts at its value in `year_start`: Great Britain's
#' diphtheria ramp from 1941 gives coverage above zero in 1950 (up to 0.2.0.9000 introduction was moved to 1950 at zero
#' coverage, so cohorts born in the early 1950s were nearly unvaccinated). Second and later doses whose first reported
#' year is after `max_first_year` (1995) are not back-filled; a first dose always is, as is a dose borrowed from a
#' predecessor or parent state before the country's first report (see [borrow_proxy_coverage()]).
#'
#' For measles only the first dose follows this ramp: the second dose (MCV2), introduced decades after the first, starts
#' at its own first report, unless [vaccination_introduction_years] gives its introduction year. Then it rises linearly
#' from 0 at introduction to its first reported value over `scale_up_years` (5, or by its first report if that is
#' sooner), and is held there until its first report (WUENIC reports MCV2 from 2000, while Sweden and Finland gave it
#' from 1982, the United States from 1989 and Great Britain from 1996). A linear scale-up from zero follows EPI50
#' (Shattock et al. 2024), which ramps coverage over the six years 1974-80. Coverage of a dose does not exceed that of
#' the dose before it in the same year. Boosters (doses 4 and over) are not back-filled.
#'
#' @param processed_vaccination Routine coverage (percent) with columns `year`, `dose_order` and `coverage`.
#' @param disease Disease name (lowercase).
#' @param iso 3-letter ISO country code.
#' @param year_start First model year.
#' @param doc,introduction_years Tables like [vaccination_pre1980_doc] and [vaccination_introduction_years].
#' @param max_first_year Latest first reported year of a second or later dose that is still back-filled.
#' @param scale_up_years Years over which a later dose with a documented introduction year reaches its first reported
#'   value.
#' @param reported Coverage before overrides, or `NULL`; where an override lowers a dose's first value the years
#'   before are back-filled to the reported value.
#'
#' @return `processed_vaccination` with extra rows before each dose's first reported year.
#' @keywords internal
backfill_pre1980_coverage <- function(processed_vaccination, disease, iso, year_start,
                                      doc = PREVAIL::vaccination_pre1980_doc,
                                      introduction_years = PREVAIL::vaccination_introduction_years,
                                      max_first_year = 1995, reported = NULL, scale_up_years = 5) {
  pv <- data.table::as.data.table(processed_vaccination)
  if (nrow(pv) == 0) return(pv)
  if ("vaccine_description" %in% names(pv)) {
    pv <- pv[!grepl("birth|neonatal|pregnant|maternal", pv$vaccine_description, ignore.case = TRUE), ]
  }

  assumptions <- pre1980_assumptions(disease, iso, doc, introduction_years)
  if (is.null(assumptions)) return(pv)
  intro <- assumptions$introduction_year
  start <- max(intro, year_start)

  generated <- list()
  pre_rows <- list()
  doses <- sort(unique(pv$dose_order[!is.na(pv$dose_order) & pv$dose_order <= 3]))
  # the second measles dose came decades after the first, so only the first follows the ramp; a later dose with a
  # documented introduction year is back-filled from that year
  later <- assumptions$later_doses
  if (tolower(disease) == "measles") doses <- doses[doses == 1 | as.character(doses) %in% names(later)]
  for (d in doses) {
    sub <- pv[!is.na(pv$dose_order) & pv$dose_order == d]
    first_year <- min(sub$year)
    documented <- d >= 2 && as.character(d) %in% names(later)
    if (documented) {
      d_start <- max(later[[as.character(d)]], year_start)
      if (first_year <= d_start) next
    } else if (first_year <= start || (d >= 2 && first_year > max_first_year)) {
      next
    }
    at_first <- sub[sub$year == first_year]
    template <- at_first[which.max(at_first$coverage)]
    first_value <- template$coverage
    # where an override lowers the first value (Swedish pertussis, none given 1979 to 1995), the years before are
    # still back-filled to the reported value
    if (!is.null(reported)) {
      r <- reported[!is.na(reported$dose_order) & reported$dose_order == d & reported$year == first_year]
      if (nrow(r) > 0) first_value <- max(first_value, r$coverage)
    }
    if (documented) {
      # from its documented introduction, a later dose rises linearly to its first reported value over
      # `scale_up_years` (or by its first report, if that is sooner), and is held there until its first report
      intro_d <- later[[as.character(d)]]
      years <- d_start:(first_year - 1)
      values <- stats::approx(c(intro_d, min(intro_d + scale_up_years, first_year)), c(0, first_value), xout = years,
                              rule = 2)$y
    } else {
      # an introduction before the first model year is kept, so the ramp starts at its value in that year
      years <- start:(first_year - 1)

      x <- c(intro, first_year)
      y <- c(0, first_value)
      c70 <- assumptions$coverage_1970
      if (!is.na(c70) && intro < 1970 && first_year > 1970) {
        # the ramp does not rise above the first reported value, except where coverage is documented to have fallen
        if (!assumptions$fell_before_first_report) c70 <- min(c70, first_value)
        x <- c(intro, 1970, first_year)
        y <- c(0, c70, first_value)
      }
      values <- stats::approx(x, y, xout = years, rule = 2, ties = "ordered")$y
    }

    # a dose is not more widely given than the one before it
    lower <- as.numeric(names(generated))
    lower <- lower[lower < d]
    prev_dose <- if (length(lower)) max(lower) else d - 1
    if (d > 1) {
      prev <- generated[[as.character(prev_dose)]]
      prev_obs <- pv[!is.na(pv$dose_order) & pv$dose_order == prev_dose]
      prev_obs <- tapply(prev_obs$coverage, prev_obs$year, max)
      prev_all <- c(prev, prev_obs[!(names(prev_obs) %in% names(prev))])
      cap <- prev_all[as.character(years)]
      values <- ifelse(is.na(cap), values, pmin(values, cap))
    }
    generated[[as.character(d)]] <- stats::setNames(values, years)

    pre_rows[[length(pre_rows) + 1]] <- data.table::rbindlist(lapply(seq_along(years), function(i) {
      row <- data.table::copy(template)
      row$year <- years[i]
      row$coverage <- values[i]
      row
    }))
  }

  data.table::rbindlist(c(pre_rows, list(pv)), use.names = TRUE, fill = TRUE)[order(year)]
}

#' Pre-1980 Routine Coverage
#'
#' Applies the documented overrides and the pre-1980 back-fill to a country's routine coverage.
#'
#' @param processed_vaccination Routine coverage (percent).
#' @param disease Disease name (lowercase).
#' @param iso 3-letter ISO country code.
#' @param year_start First model year.
#' @param doc,introduction_years,overrides Tables like [vaccination_pre1980_doc], [vaccination_introduction_years] and
#'   [vaccination_overrides].
#'
#' @return Routine coverage with pre-1980 rows added.
#' @keywords internal
expand_routine_coverage <- function(processed_vaccination, disease, iso, year_start,
                                    doc = PREVAIL::vaccination_pre1980_doc,
                                    introduction_years = PREVAIL::vaccination_introduction_years,
                                    overrides = PREVAIL::vaccination_overrides) {
  processed_vaccination <- data.table::as.data.table(processed_vaccination)
  reported <- processed_vaccination
  processed_vaccination <- apply_coverage_overrides(processed_vaccination, overrides, disease, iso)
  backfill_pre1980_coverage(processed_vaccination, disease = disease, iso = iso, year_start = year_start,
                            doc = doc, introduction_years = introduction_years, reported = reported)
}

#' Fill a Missing First DTP Dose From the Third
#'
#' Some countries report DTP3 for years in which they report no DTP1 (Sierra Leone and Liberia before 1999, Hong Kong,
#' Macao and Bermuda before 2000-01). Without this, dose 1 would be zero before its first report and, as no dose
#' exceeds the one before it, dose 3 would be zeroed too. In those years dose 1 takes the coverage of dose 3: everyone
#' with a third dose had a first, so this is a lower bound.
#'
#' @param routine Processed routine coverage with columns `year`, `dose_order` and `coverage`.
#' @return `routine` with dose 1 rows added before its first report.
#' @keywords internal
fill_first_dose <- function(routine) {
  pv <- data.table::as.data.table(routine)
  if (nrow(pv) == 0 || !"dose_order" %in% names(pv)) return(pv)
  ok <- !is.na(pv$dose_order)
  first1 <- suppressWarnings(min(pv$year[ok & pv$dose_order == 1]))
  third <- pv[ok & pv$dose_order == 3 & pv$year < first1]
  if (nrow(third) == 0) return(pv)
  third <- third[order(third$year, -third$coverage)]
  third <- third[!duplicated(third$year)]
  third$dose_order <- 1
  if ("vaccine" %in% names(third)) third$vaccine <- sub("3$", "1", third$vaccine)
  data.table::rbindlist(list(pv, third), use.names = TRUE, fill = TRUE)[order(year)]
}

#' Borrow a Proxy Country's Coverage Before a Country's First Report
#'
#' Successor states and territories have no data for the years before their first report (Montenegro to 2005, South
#' Sudan to 2006, Timor-Leste to 2001, Kosovo to 2019; several territories to 2017), when their children were
#' vaccinated by the predecessor or parent state's programme. For each primary dose, the years before the country's
#' own first report of that dose take the proxy's reported coverage (see [vaccination_country_proxies]). Where the
#' country's own coverage is documented to have been lower than the proxy's ([vaccination_proxy_caps]: South Sudan,
#' whose 2006 household survey found DTP3 24\% against Sudan's 55\%), the borrowed coverage of a dose is capped at the
#' documented value. The pre-1980 back-fill then applies as for any country.
#'
#' @param routine Processed routine coverage of the country (percent).
#' @param proxy_routine Processed routine coverage of the proxy country.
#' @param cap Upper limit (percent) on the borrowed coverage, named by dose order, or `NULL` for none.
#' @return `routine` with the proxy's rows added before each dose's first report.
#' @keywords internal
borrow_proxy_coverage <- function(routine, proxy_routine, cap = NULL) {
  pv <- data.table::as.data.table(routine)
  px <- data.table::as.data.table(proxy_routine)
  if (nrow(px) == 0) return(pv)
  px <- px[!is.na(px$dose_order) & px$dose_order <= 3]
  own <- pv[!is.na(pv$dose_order)]
  first <- vapply(px$dose_order, function(d) suppressWarnings(min(own$year[own$dose_order == d])), numeric(1))
  add <- px[px$year < first]
  if (nrow(add) == 0) return(pv)
  if (length(cap)) {
    limit <- cap[as.character(add$dose_order)]
    add$coverage <- ifelse(is.na(limit), add$coverage, pmin(add$coverage, limit))
  }
  data.table::rbindlist(list(pv, add), use.names = TRUE, fill = TRUE)[order(year)]
}

#' Drop One-Year Drops in Reported Coverage
#'
#' Booster coverage comes from administrative and official figures where WUENIC has none, and some of these fall for
#' a single year and recover the next (Armenia's 4th diphtheria dose: 92\% in 2019, 4\% in 2020, back in 2021). A
#' value less than half of both the previous and the next year's value of the same dose is taken as a reporting error
#' and dropped, so the year is interpolated between its neighbours.
#'
#' @param routine Processed routine coverage with columns `year`, `dose_order` and `coverage`.
#' @return `routine` without the one-year drops.
#' @keywords internal
drop_coverage_glitches <- function(routine) {
  pv <- data.table::as.data.table(routine)
  if (nrow(pv) < 3) return(pv)
  pv <- pv[order(pv$dose_order, pv$year)]
  key <- paste(pv$dose_order, pv$year)
  value <- function(dy) pv$coverage[match(paste(pv$dose_order, pv$year + dy), key)]
  glitch <- !is.na(value(-1)) & !is.na(value(1)) & pv$coverage < 0.5 * value(-1) & pv$coverage < 0.5 * value(1)
  pv[!glitch]
}
