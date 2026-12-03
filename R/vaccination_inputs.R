#' Convert WHO Schedule Ages to Years
#'
#' Converts the `age_administered` strings of the WHO vaccination schedule (for example `"M9"`, `"W6"`, `"Y1"`,
#' `"Y11-Y12"`, `">=Y65"`) to ages in years. Each element is converted on its own, in its own unit. A range is
#' given the midpoint of its two ends, and a part of a range without a unit letter takes the unit of the other part.
#' `"B"` (birth) is age zero. Ages given relative to an earlier dose (a leading `"+"`) are returned as the offset and
#' flagged in the `relative` attribute, so that the caller can add them to the earlier dose.
#'
#' @param x Character vector of schedule ages.
#'
#' @return Numeric vector of ages in years (`NA` where the string cannot be read), with a logical attribute
#'   `relative`.
#' @keywords internal
parse_schedule_age <- function(x) {
  x <- toupper(trimws(as.character(x)))
  relative <- !is.na(x) & grepl("^\\+", x)
  unit_years <- c(Y = 1, M = 1 / 12, W = 1 / 52, D = 1 / 365)

  one <- function(s) {
    if (is.na(s) || !nzchar(s)) return(NA_real_)
    if (s %in% c("B", "BIRTH")) return(0)
    s <- gsub("^[+<>=]+", "", s)
    parts <- strsplit(s, "-", fixed = TRUE)[[1]]
    parts <- parts[nzchar(parts)]
    if (!length(parts) || length(parts) > 2) return(NA_real_)
    unit <- sub("^([YMWD])?.*$", "\\1", parts)
    num <- suppressWarnings(as.numeric(sub("^[YMWD]", "", parts)))
    if (anyNA(num) || all(unit == "")) return(NA_real_)
    unit[unit == ""] <- unit[unit != ""][1]
    mean(num * unit_years[unit])
  }

  out <- vapply(x, one, numeric(1), USE.NAMES = FALSE)
  attr(out, "relative") <- relative
  out
}

#' Daily Vaccination Probability that Achieves a Target Coverage
#'
#' The model moves people out of an age group at a constant rate (`aging_rate` per day), so the time spent in a
#' group is geometric rather than a fixed number of years. With a daily vaccination probability `p` (applied after
#' ageing on each day, as in the model) the share of a cohort that has been vaccinated by the time it leaves the
#' group is `p / (a + p (1 - a))`. This function inverts that relationship, so that the share vaccinated on leaving
#' the group equals `coverage`:
#' \deqn{p = \frac{a c}{1 - c (1 - a)}}
#' which is close to `a c / (1 - c)`: the ageing rate times the odds of being vaccinated.
#'
#' PREVAIL 0.1.0 used `1 - (1 - c)^(1/365)` spread over the years in the age group, which assumes everyone spends
#' exactly that many years in the group: a reported coverage of 90\% then gave about 70\% in the model and no input
#' could give more than about 82\%.
#'
#' The relationship is exact for a steady flow of people through the age group. Where the number of births is
#' changing quickly the share vaccinated in the model drifts from the target by up to about a percentage point.
#'
#' The rate applies across the whole age group, from its first day. With the default five-year age groups a dose
#' scheduled at 9 months is given at a constant rate from birth to age 5, so the model's infants are as likely to be
#' vaccinated as its four year olds: too many vaccinated infants and too few vaccinated four year olds, with the
#' right coverage on leaving the group. The age structure cannot do better than this; for questions about infants
#' use finer age groups (for example `new_age_breaks = c(0, 1, 2, 5, 10, ...)`).
#'
#' `coverage_accuracy` multiplies the odds of being vaccinated, to represent true coverage differing from reported
#' coverage: 1 takes the data at face value, 2 halves the unvaccinated share when coverage is high, 0.5 roughly
#' doubles it.
#'
#' @param coverage Target coverage (proportion) on leaving the age group. For second and later doses this is the
#'   coverage among those who have had the previous dose.
#' @param aging_rate Daily probability of ageing out of the model age group in which the dose is given.
#' @param coverage_accuracy Multiplier on the odds of vaccination. Default 1.
#' @param max_coverage Coverage is capped at this value (default 0.99) so that the rate stays finite.
#'
#' @return Daily vaccination probability, between 0 and 1.
#' @keywords internal
coverage_to_daily_rate <- function(coverage, aging_rate, coverage_accuracy = 1, max_coverage = 0.99) {
  c_use <- adjust_coverage_odds(coverage, coverage_accuracy, max_coverage)
  rate <- aging_rate * c_use / (1 - c_use * (1 - aging_rate))
  pmin(pmax(rate, 0), 1)
}

#' Apply a Coverage Accuracy Multiplier to a Coverage
#'
#' Multiplies the odds of a coverage by `coverage_accuracy` and converts back to a proportion.
#'
#' @inheritParams coverage_to_daily_rate
#' @return Adjusted coverage (proportion).
#' @keywords internal
adjust_coverage_odds <- function(coverage, coverage_accuracy = 1, max_coverage = 0.99) {
  c_use <- pmin(pmax(coverage, 0), max_coverage)
  coverage_accuracy * c_use / (1 - c_use + coverage_accuracy * c_use)
}

#' Daily Ageing Probability of Each Model Age Group
#'
#' @param aggregate_age Logical; whether single years of age are aggregated into `new_age_breaks`.
#' @param new_age_breaks Age break points of the aggregated groups.
#'
#' @return Numeric vector (one value per age group when aggregated, otherwise a single value).
#' @keywords internal
model_aging_rate <- function(aggregate_age, new_age_breaks) {
  if (!aggregate_age) return(1 / 365)
  breaks <- new_age_breaks
  breaks[length(breaks)] <- 101
  1 / (365 * diff(breaks))
}

#' Routine Vaccination Rates for One Birth Cohort Under Annual Cohort Ageing
#'
#' With annual cohort ageing a birth cohort spends its year of birth in age group 0 (entering through the year) and
#' each later calendar year in the next group, so a rate in age group `a` and year `y` applies to one cohort only. This
#' finds, dose by dose, the constant daily probabilities that take the cohort's cumulative coverage to its targets,
#' following the cohort through each year with births spread evenly over the year of birth and each dose given only to
#' those who hold the dose before it (as the model does). A cohort reaches scheduled age `s` in its calendar year of
#' age `floor(s)` for a share `1 - (s - floor(s))` of its members and in the next for the rest, so dose `d` is given in
#' those two age groups, with the coverage of the calendar year in which each part reaches the age: by the end of age
#' group `floor(s)` the cohort reaches `(1 - f) * target[1, d]`, and by the end of the next `(1 - f) * target[1, d] +
#' f * target[2, d]`, with `f = s - floor(s)`. Targets that cannot be reached (more than hold the dose before) are
#' reached as far as possible.
#'
#' `catchup` gives a dose to those with no dose at `catchup_age` (measles dose 2 reaching children who missed dose 1,
#' see [mcv2_reach_split()]): it moves them into the dose-1 strata, split between two years of age in the same way,
#' with the cohort's share holding at least one dose rising by `catchup` on top of dose 1. The model has one rate out
#' of the unvaccinated stratum, so where this falls in a year of age that also gives dose 1 the two are combined
#' (`1 - (1 - r1) (1 - r)`). It is solved after dose 1 and before dose 2, so dose 2 is solved with it in place.
#'
#' @param targets Matrix with two rows (coverage of each dose in the two calendar years in which the cohort reaches
#'   its scheduled age) and one column per dose: cumulative coverage, each dose's share of the cohort.
#' @param ages Scheduled age of each dose in years.
#' @param catchup `NULL` (default), or the share of the cohort given one dose at `catchup_age` with no dose before, in
#'   each of the two calendar years in which it reaches that age (as a row of `targets`).
#' @param catchup_age Age in years of the `catchup` dose.
#' @return Matrix of daily probabilities, one row per age group from 0 and one column per dose, with a last column
#'   for `catchup` (out of the unvaccinated stratum) if it is given.
#' @keywords internal
cohort_routine_rates <- function(targets, ages, catchup = NULL, catchup_age = NA_real_) {
  n <- length(ages)
  catch <- !is.null(catchup) && n >= 1 && sum(catchup) > 0
  g0 <- floor(ages)
  late <- ages - g0
  all_ages <- if (catch) c(ages, catchup_age) else ages
  n_groups <- max(floor(all_ages) + (all_ages > floor(all_ages))) + 1
  rates <- matrix(0, n_groups, n + catch)
  # daily transition of the shares with 0..n doses, and the year in a group
  daily <- function(r) {
    m <- diag(n + 1)
    for (d in seq_len(n)) {
      leave <- if (catch && d == 1) 1 - (1 - r[1]) * (1 - r[n + 1]) else r[d]
      m[d, d] <- m[d, d] - leave
      m[d + 1, d] <- m[d + 1, d] + leave
    }
    m
  }
  # M^k and the sum of M^1..M^k, by doubling
  pow_sum <- function(m, k) {
    if (k == 1) return(list(p = m, s = m))
    h <- pow_sum(m, k %/% 2)
    p <- h$p %*% h$p
    s <- h$s + h$p %*% h$s
    if (k %% 2 == 1) {
      p <- p %*% m
      s <- s + p
    }
    list(p = p, s = s)
  }
  year_end <- function(a, r, start) {
    ps <- pow_sum(daily(r), 365)
    if (a == 0) as.vector(ps$s %*% start) / 365 else as.vector(ps$p %*% start)
  }
  start0 <- c(1, rep(0, n))
  states <- function(upto) {
    p <- start0
    out <- list()
    for (a in 0:upto) {
      out[[a + 1]] <- p
      p <- year_end(a, rates[a + 1, ], p)
    }
    out[[upto + 2]] <- p
    out
  }
  at_least <- function(p, d) sum(p[(d + 1):(n + 1)])
  # rate of column `col` in age group `a` that takes the share with at least `level` doses to `target`
  solve_group <- function(a, col, start, target, level = col) {
    f <- function(r) {
      rr <- rates[a + 1, ]
      rr[col] <- r
      at_least(year_end(a, rr, start), level) - target
    }
    if (target <= at_least(start, level) + 1e-12) return(0)
    f1 <- f(1)
    if (f1 <= 0) return(1)
    # already met by the other rates of the group (dose 1 alongside a catch-up that adds almost nothing)
    f0 <- f(0)
    if (f0 >= 0) return(0)
    stats::uniroot(f, c(0, 1), f.lower = f0, f.upper = f1, tol = 1e-9)$root
  }
  # column `col` given in age groups g and g + 1 (if lt > 0), reaching t1 and t2 at their ends
  solve_dose <- function(col, level, g, t1, t2, lt) {
    st <- states(g)
    rates[g + 1, col] <<- solve_group(g, col, st[[g + 1]], t1, level)
    if (lt > 0) {
      st <- states(g + 1)
      rates[g + 2, col] <<- solve_group(g + 1, col, st[[g + 2]], t2, level)
    }
  }
  for (k in if (catch) append(seq_len(n), n + 1, after = 1) else seq_len(n)) {
    if (k <= n) {
      t1 <- (1 - late[k]) * targets[1, k]
      t2 <- t1 + late[k] * targets[2, k]
      if (t2 <= 0) next
      solve_dose(k, k, g0[k], t1, t2, late[k])
    } else {
      # at least one dose: dose 1 so far, plus the catch-up so far
      dose1_by <- function(a) {
        if (a < g0[1]) 0 else (1 - late[1]) * targets[1, 1] + (a > g0[1]) * late[1] * targets[2, 1]
      }
      gc <- floor(catchup_age)
      lc <- catchup_age - gc
      t1 <- dose1_by(gc) + (1 - lc) * catchup[1]
      t2 <- dose1_by(gc + 1) + (1 - lc) * catchup[1] + lc * catchup[2]
      solve_dose(n + 1, 1, gc, t1, t2, lc)
    }
  }
  rates
}

#' Routine Coverage as the Model Gives It
#'
#' Reported coverage is taken to differ from true coverage in three ways, each an odds multiplier (see
#' [adjust_coverage_odds()]):
#'
#' * `coverage_accuracy` on the odds of dose 1 from its first reported (WUENIC) year on. DHS card-plus-recall checks
#'   find WUENIC dose 1 close to survey coverage (MCV1 odds ratio 0.98, DTP1 1.03), so its default is 1; it is the
#'   country-level term a fit estimates.
#' * `backfill_odds` on the odds of dose 1 in years before the first report, which are back-filled by assumption
#'   ([backfill_pre1980_coverage()]); default 1.
#' * `dtp3_odds` on the odds of DTP3, fixed at 0.8 for diphtheria and pertussis: DHS surveys find marginal DTP3
#'   coverage over-reported (odds ratio about 0.8 against WUENIC) while DTP1 is not (1.03). Adjusted DTP3 odds are the
#'   reported DTP3 odds times the dose-1 multiplier of the year (`coverage_accuracy` or `backfill_odds`) times
#'   `dtp3_odds`, capped at adjusted DTP1. The second DTP dose, which WUENIC does not report, stays midway between the
#'   first and third.
#'
#' Every other dose (MCV2, DTP boosters) keeps its reported coverage among those with the dose before it. Campaign
#' coverage is not adjusted. The matrix returned is each dose's share of the cohort; with `mcv2_reach` above 0 part of
#' MCV2 then goes to children without MCV1 when the rates are built ([build_vaccination_rates()],
#' [mcv2_reach_split()]), on top of these multipliers: `c1` is dose 1 after `coverage_accuracy` or `backfill_odds`,
#' and `c2` is that `c1` times the reported MCV2 coverage among MCV1 recipients. Up to 0.2.0.9000 one `coverage_accuracy` multiplied the odds of every routine dose in
#' every year, back-filled or not, and of every campaign.
#'
#' @param routine_coverage Matrix from [routine_dose_coverage()] (years by dose, proportions).
#' @param years Model years (rows of `routine_coverage`).
#' @param disease Disease name.
#' @param coverage_accuracy,backfill_odds Odds multipliers on dose 1 from and before `first_report_year`.
#' @param first_report_year First year with reported coverage of dose 1.
#' @param dtp3_odds Odds multiplier on DTP3 coverage. `NULL` (default): 0.8 for diphtheria and pertussis, unused for
#'   measles.
#'
#' @return Matrix like `routine_coverage` of coverage by dose (each dose's share of the cohort, not conditional).
#' @keywords internal
adjust_routine_coverage <- function(routine_coverage, years, disease, coverage_accuracy = 1, backfill_odds = 1,
                                    first_report_year = -Inf, dtp3_odds = NULL) {
  for (x in list(coverage_accuracy, backfill_odds)) {
    if (length(x) != 1 || !is.finite(x) || x <= 0) stop("coverage_accuracy and backfill_odds must be single positive numbers")
  }
  is_dtp <- tolower(disease) %in% c("diphtheria", "pertussis")
  if (is.null(dtp3_odds)) dtp3_odds <- 0.8
  out <- routine_coverage
  n_doses <- ncol(routine_coverage)
  if (n_doses < 1) return(out)
  odds <- ifelse(years >= first_report_year, coverage_accuracy, backfill_odds)
  out[, 1] <- adjust_coverage_odds(routine_coverage[, 1], odds)
  cond <- function(d, from = d - 1) {
    ifelse(routine_coverage[, from] > 0, pmin(routine_coverage[, d] / routine_coverage[, from], 1), 0)
  }
  if (n_doses >= 2) for (d in 2:n_doses) out[, d] <- out[, d - 1] * cond(d)
  if (is_dtp && n_doses >= 3) {
    # the DHS odds ratio is on marginal DTP3 coverage, so DTP3 takes the dose-1 multiplier and dtp3_odds on its own
    # odds, and no more than DTP1
    out[, 3] <- pmin(adjust_coverage_odds(routine_coverage[, 3], odds * dtp3_odds), out[, 1])
    if (2 %in% attr(routine_coverage, "interpolated_doses")) out[, 2] <- (out[, 1] + out[, 3]) / 2
    else out[, 2] <- pmax(pmin(out[, 1] * cond(2), out[, 1]), out[, 3])
    if (n_doses >= 4) for (d in 4:n_doses) out[, d] <- out[, d - 1] * cond(d)
  }
  out
}

#' Measles Dose 2 Among Children Without Dose 1
#'
#' Splits a cohort's MCV2 coverage between children with and without MCV1. Reported coverage of each dose is its
#' share of the cohort, and up to 0.3.2 MCV2 went only to MCV1 recipients, so the share `1 - c1` never had a routine
#' dose. Second-dose and school-entry checks also reach children who missed dose 1, and `mcv2_reach` (`u`) sets how
#' far: \deqn{P(\mathrm{dose\ 2} \mid \mathrm{no\ dose\ 1}) = u c_2, \quad P(\mathrm{dose\ 2} \mid \mathrm{dose\ 1}) =
#' \frac{c_2 - (1 - c_1) u c_2}{c_1},} so that the cohort's MCV2 coverage stays `c2`. `u = 0` is the nested model
#' (dose 2 only after dose 1) and `u = 1` makes dose 2 independent of dose 1.
#'
#' `P(dose 2 | dose 1)` is capped at 1. With `c2 <= c1`, as [routine_dose_coverage()] and
#' [adjust_routine_coverage()] always give, the cap never binds. If `c2 > c1` it would, and the doses dose-1 holders
#' cannot take go to children without dose 1: `P(dose 2 | no dose 1) = max(u c2, (c2 - c1) / (1 - c1))`, which keeps
#' MCV2 coverage at `c2`.
#'
#' A child with dose 2 but not dose 1 has had one dose: the model moves them into the dose-1 strata (see
#' [cohort_routine_rates()]).
#'
#' @param c1,c2 Coverage of dose 1 and dose 2, each a share of the cohort (vectors recycled together).
#' @param reach `u`, between 0 and 1.
#' @return A list with `catchup`, the cohort share given dose 2 without dose 1 (one dose), `two`, the share with
#'   both doses, and `any`, the share with at least one dose (`c1 + catchup`).
#' @keywords internal
mcv2_reach_split <- function(c1, c2, reach) {
  if (length(reach) != 1 || is.na(reach) || reach < 0 || reach > 1) stop("mcv2_reach must be between 0 and 1")
  c1 <- pmin(pmax(c1, 0), 1)
  c2 <- pmin(pmax(c2, 0), 1)
  # max() is the cap on P(dose 2 | dose 1): what dose-1 holders cannot take goes to those without dose 1
  catchup <- pmin(pmax((1 - c1) * reach * c2, c2 - c1), 1 - c1)
  two <- pmax(c2 - catchup, 0)
  list(catchup = catchup, two = two, any = c1 + catchup)
}

#' Never-Reached Share by Birth Cohort
#'
#' The share of each birth cohort that campaigns reach only after everyone else ([sia_stratum_coverage()]), as a mix
#' between a fixed share (`base`, DynaMICE's 7.7\%) and the share of the cohort without DTP1 (1 - WUENIC DTP1 in its
#' birth year, the country-specific zero-dose share): \eqn{h = (1 - u) \, base + u (1 - DTP1)}. DTP1 before its
#' first report takes the first reported value, and after the last the last.
#'
#' @param iso Country code.
#' @param years Birth years.
#' @param mix The mix `u`, between 0 and 1.
#' @param base Fixed share. Default 0.077.
#' @param routine_vaccination WHO routine coverage data.
#' @return Shares named by birth year.
#' @keywords internal
never_reached_by_cohort <- function(iso, years, mix, base = 0.077, routine_vaccination = PREVAIL::WHO_vaccination_routine) {
  if (length(mix) != 1 || is.na(mix) || mix < 0 || mix > 1) stop("sia_never_reached_mix must be between 0 and 1")
  rv <- as.data.frame(routine_vaccination)
  rv <- rv[rv$iso3 == iso & rv$vaccine == "DTPCV1" & !is.na(rv$coverage), , drop = FALSE]
  if ("coverage_category" %in% names(rv) && any(rv$coverage_category == "WUENIC")) {
    rv <- rv[rv$coverage_category == "WUENIC", , drop = FALSE]
  }
  dtp1 <- if (nrow(rv)) {
    by_year <- tapply(rv$coverage, rv$year, max) / 100
    stats::approx(as.numeric(names(by_year)), as.numeric(by_year), xout = years, rule = 2)$y
  } else {
    rep(1 - base, length(years))
  }
  h <- (1 - mix) * base + mix * (1 - pmin(pmax(dtp1, 0), 1))
  stats::setNames(pmin(h, 0.99), years)
}

#' Routine Coverage by Dose and Year
#'
#' Turns the processed routine coverage data into one coverage series per modelled dose, covering every model year.
#'
#' * Coverage is zero before the first year with data, interpolated linearly across gaps, and carried forward after
#'   the last year with data.
#' * A dose with no data that sits between two doses with data is given the mean of its neighbours. WUENIC reports
#'   DTP1 and DTP3 only, so this is how the second DTP dose gets a coverage (in 0.1.0 it had none, and nobody in the
#'   model could progress beyond one dose).
#' * Doses beyond the number the model represents (for example the fourth, fifth and sixth diphtheria doses) are
#'   dropped: the model has no strata for them.
#' * Coverage of a dose is not allowed to exceed coverage of the dose before it.
#'
#' @param vaccination_data Processed routine vaccination data with columns `year`, `dose_order` and `coverage`.
#' @param n_doses Number of doses the model represents.
#' @param years Model years.
#' @param percent Logical; is `coverage` in percent (WHO data) rather than a proportion (custom data)?
#'
#' @return A matrix of coverage proportions with one row per year and one column per dose. The attribute
#'   `interpolated_doses` lists doses whose coverage was taken from neighbouring doses and `last_data_year` gives
#'   the last year with data for each dose.
#' @keywords internal
routine_dose_coverage <- function(vaccination_data, n_doses, years, percent = TRUE) {

  out <- matrix(0, nrow = length(years), ncol = n_doses, dimnames = list(years, paste0("dose", seq_len(n_doses))))
  has_data <- rep(FALSE, n_doses)
  last_data_year <- rep(NA_integer_, n_doses)

  df <- as.data.frame(vaccination_data)
  if (nrow(df) > 0 && "vaccine_description" %in% names(df)) {
    df <- df[!grepl("birth|neonatal|pregnant|maternal", df$vaccine_description, ignore.case = TRUE), , drop = FALSE]
  }
  if (nrow(df) > 0) {
    df <- df[!is.na(df$coverage) & !is.na(df$dose_order) & df$dose_order >= 1 & df$dose_order <= n_doses, , drop = FALSE]
  }

  for (d in seq_len(n_doses)) {
    sub <- df[df$dose_order == d, , drop = FALSE]
    if (nrow(sub) == 0) next
    by_year <- tapply(sub$coverage, sub$year, max)
    yr <- as.numeric(names(by_year))
    val <- as.numeric(by_year) / if (percent) 100 else 1
    series <- if (length(yr) == 1) {
      rep(val, length(years))
    } else {
      stats::approx(yr, val, xout = years, method = "linear", rule = 2, ties = "ordered")$y
    }
    series[years < min(yr)] <- 0
    out[, d] <- pmin(pmax(series, 0), 1)
    has_data[d] <- TRUE
    last_data_year[d] <- max(yr)
  }

  interpolated <- integer(0)
  for (d in seq_len(n_doses)) {
    if (has_data[d] || d == 1 || d == n_doses) next
    lower <- max(which(has_data & seq_len(n_doses) < d), -Inf)
    upper <- min(which(has_data & seq_len(n_doses) > d), Inf)
    if (is.finite(lower) && is.finite(upper)) {
      weight <- (d - lower) / (upper - lower)
      out[, d] <- (1 - weight) * out[, lower] + weight * pmin(out[, upper], out[, lower])
      interpolated <- c(interpolated, d)
    }
  }

  if (n_doses > 1) {
    for (d in 2:n_doses) out[, d] <- pmin(out[, d], out[, d - 1])
  }

  attr(out, "interpolated_doses") <- interpolated
  attr(out, "last_data_year") <- last_data_year
  out
}

#' Age at Which Each Routine Dose is Given
#'
#' Looks up the scheduled age of each modelled dose in each model year from a schedule returned by
#' [filter_vaccine_schedule()]. The schedule in force is the latest one dated on or before the year, or the
#' earliest one if all are later. Where several products are scheduled for the same dose the youngest age is used.
#' A dose with no schedule entry takes the age of the previous dose (one year of age for a first dose).
#'
#' @param schedule Output of [filter_vaccine_schedule()].
#' @param n_doses Number of doses the model represents.
#' @param years Model years.
#'
#' @return A matrix of ages in years, one row per year and one column per dose.
#' @keywords internal
routine_dose_ages <- function(schedule, n_doses, years) {
  out <- matrix(NA_real_, nrow = length(years), ncol = n_doses, dimnames = list(years, paste0("dose", seq_len(n_doses))))
  schedule <- as.data.frame(schedule)
  schedule <- schedule[!is.na(schedule$age_years), , drop = FALSE]
  schedule_years <- sort(unique(schedule$year))

  for (sy in schedule_years) {
    rows <- if (sy == min(schedule_years)) years < sy | years >= sy else years >= sy
    this <- schedule[schedule$year == sy, , drop = FALSE]
    for (d in seq_len(n_doses)) {
      ages <- this$age_years[this$schedulerounds == d]
      if (length(ages)) out[rows, d] <- min(ages)
    }
  }

  for (d in seq_len(n_doses)) {
    missing <- is.na(out[, d])
    if (any(missing)) out[missing, d] <- if (d == 1) 1 else out[missing, d - 1]
  }
  out
}

#' Vaccine Protection and Waning by Vaccination Stratum
#'
#' Assigns the protection and waning values of the vaccine parameter table to the model's vaccination strata.
#'
#' The model has one unvaccinated stratum (1) and two strata per dose. Dose `d` is given into its short-term
#' stratum (index `2d + 1`), which wanes at `short_term_waning` into its long-term stratum (index `2d`), which in
#' turn wanes at `long_term_waning` to unvaccinated.
#' So short-term protection belongs on the odd strata and long-term protection on the even strata. A waning duration
#' of `Inf` means no waning: diphtheria's long-term strata never return to unvaccinated.
#'
#' In 0.1.0 the two were swapped, the row of the table was chosen by comparing the stratum index (not the dose) with
#' the table's `dose`, so that both measles doses used the second-dose row and one pertussis stratum was given the
#' sum of two rows (a protection of 1.75), and a single waning rate (the slowest in the table) was used for every
#' stratum.
#'
#' A dose takes the table row tagged with its own number where there is one. For measles (rows 1 and 2) that is every
#' dose. For DTP the `dose` tag is the number of doses received when the estimate applies (diphtheria 3, 4 and 5;
#' pertussis 3 and 5). A dose without its own row takes the first row if it is one of the `n_primary` primary doses
#' and the last row if it is a booster (doses 4 to 6, see [dtp_booster_schedule()]): diphtheria doses 1 and 2 take the
#' three-dose row and dose 6 the five-dose row, pertussis dose 4 the booster row. That overstates protection after one
#' or two primary doses; values for partial courses belong in the table as their own rows, not in code.
#'
#' `duration_scale` multiplies every waning duration (short- and long-term) and `long_term_protection_odds`
#' multiplies the odds of long-term protection, so that fitting can vary waning and long-term protection with one
#' number each, keeping the differences between doses in the table.
#'
#' @param vaccine_parameters Vaccine parameter table for one disease, with columns `parameter`, `value`, `dose`.
#' @param n_vacc Number of vaccination strata in the model.
#' @param vaccine_waning Logical; if `FALSE` vaccine protection does not wane (both waning rates are zero and
#'   everyone stays in the short-term stratum of their last dose).
#' @param n_primary Number of doses in the primary series (3 for DTP): doses without their own row take the table's
#'   first row if primary and its last otherwise. `NULL` (measles): each dose takes its own row, or the first row if it
#'   has none.
#' @param duration_scale Multiplier on every waning duration in the table. Default 1.
#' @param long_term_protection_odds Multiplier on the odds of long-term protection. Default 1.
#'
#' @return A list with `protection`, `short_term_waning` and `long_term_waning` (vectors of length `n_vacc`; waning
#'   as daily probabilities) and `table`, a data frame describing each dose.
#' @keywords internal
vaccine_strata_parameters <- function(vaccine_parameters, n_vacc, vaccine_waning = TRUE, n_primary = NULL,
                                      duration_scale = 1, long_term_protection_odds = 1) {
  if (length(duration_scale) != 1 || !is.finite(duration_scale) || duration_scale <= 0) {
    stop("duration_scale must be a single positive number")
  }
  if (length(long_term_protection_odds) != 1 || !is.finite(long_term_protection_odds) || long_term_protection_odds <= 0) {
    stop("long_term_protection_odds must be a single positive number")
  }

  n_doses <- (n_vacc - 1) / 2
  protection <- short_w <- long_w <- rep(0, n_vacc)
  if (n_doses < 1) {
    return(list(protection = protection, short_term_waning = short_w, long_term_waning = long_w, table = data.frame()))
  }

  vp <- as.data.frame(vaccine_parameters)
  table_doses <- sort(unique(vp$dose))
  get <- function(dose, parameter) {
    v <- vp$value[vp$dose == dose & vp$parameter == parameter]
    if (length(v) == 0) stop(sprintf("Vaccine parameter '%s' missing for dose %s", parameter, dose))
    v[1]
  }

  rows <- lapply(seq_len(n_doses), function(d) {
    table_dose <- if (d %in% table_doses) {
      d
    } else if (!is.null(n_primary)) {
      if (d <= n_primary) min(table_doses) else max(table_doses)
    } else {
      min(table_doses)
    }
    long_p <- get(table_dose, "long_term_protection")
    data.frame(
      dose = d,
      table_dose = table_dose,
      short_stratum = 2 * d + 1,
      long_stratum = 2 * d,
      short_term_protection = get(table_dose, "short_term_protection"),
      long_term_protection = long_term_protection_odds * long_p / (1 - long_p + long_term_protection_odds * long_p),
      short_term_waning_years = if (vaccine_waning) duration_scale * get(table_dose, "short_term_waning") else NA_real_,
      long_term_waning_years = if (vaccine_waning) duration_scale * get(table_dose, "long_term_waning") else NA_real_
    )
  })
  tab <- do.call(rbind, rows)

  protection[tab$short_stratum] <- tab$short_term_protection
  protection[tab$long_stratum] <- tab$long_term_protection
  if (vaccine_waning) {
    # an infinite duration is no waning (1 / Inf = 0)
    short_w[tab$short_stratum] <- 1 / (tab$short_term_waning_years * 365)
    long_w[tab$long_stratum] <- 1 / (tab$long_term_waning_years * 365)
  }

  if (any(protection < 0 | protection > 1)) stop("Vaccine protection must be between 0 and 1")

  list(protection = protection, short_term_waning = short_w, long_term_waning = long_w, table = tab)
}

#' Should Vaccine Protection Wane?
#'
#' Resolves the `vaccine_waning` argument of the wrappers. `"default"` switches waning off for measles and uses the
#' vaccine parameter table for every other disease.
#'
#' The table has one-dose measles protection falling from 93\% to 85\% after 15 years and to nothing after a further
#' 25. Estimates of the waning of measles vaccine protection are far slower, about 0.04\% a year (Robert et al.,
#' Lancet Public Health 2024). The table's values did not matter while transmission was switched off from 1980,
#' but with transmission on they make measles endemic among adults in high-coverage settings.
#'
#' @param vaccine_waning `"default"`, `"table"`, `"none"`, or a logical.
#' @param disease Disease name.
#' @return Logical.
#' @keywords internal
resolve_vaccine_waning <- function(vaccine_waning, disease) {
  if (is.logical(vaccine_waning) && length(vaccine_waning) == 1 && !is.na(vaccine_waning)) return(vaccine_waning)
  vaccine_waning <- match.arg(vaccine_waning, c("default", "table", "none"))
  switch(vaccine_waning,
         default = !identical(tolower(disease), "measles"),
         table = TRUE,
         none = FALSE)
}

#' Campaign Coverage of Vaccinated and Unvaccinated Children
#'
#' Campaign (SIA) coverage is doses over the target population. Given to every vaccination stratum alike, repeated
#' campaigns took cohorts with 20-50\% routine coverage to 95\% or more ever vaccinated. The default rule
#' (`rule = "dynamice"`) is that of DynaMICE, the LSHTM measles model of the Vaccine Impact Modelling Consortium
#' (Auzenbergs et al. Lancet Glob Health 2023;11:e1194-204, Methods; code `SIAcov` in
#' github.com/lshtm-vimc/dynamice, `vaccine2019_sia_adjBeta_mcv2_siaNever.F95`):
#'
#' * Campaign doses are distributed at random among the target population, except for a share `never_reached`
#'   (7.7\%, the mean share of 1-year-olds in 92 low- and middle-income countries in 2010-19 who had none of DTP,
#'   BCG, measles or polio vaccine; Cata-Preta et al. Vaccine 2021;39:4564-70) who are reached only once everybody
#'   else has had a campaign dose. With `z` the share of the cohort with no dose and `h = never_reached`, the
#'   reachable children all have coverage `c / (1 - h)`: the unvaccinated stratum takes `c / (1 - h) * (z - h) / z`
#'   and the vaccinated strata `c / (1 - h)`. If `z <= h`, every dose goes to the vaccinated strata (`c / (1 - z)`),
#'   and the unvaccinated stratum takes none. Both are capped at 1. A campaign with more doses than reachable
#'   children (`c > 1 - h` where all are unvaccinated) also reaches the never-reached group.
#' * Coverage above 1 (more doses than the target population) is set to 0.95, as DynaMICE does; lower coverage is
#'   used as reported. The packaged campaign coverage ([VIMC_vaccination_sia]) is capped at EPI50's 0.996, so 0.996
#'   and above count as above 1.
#'
#' DynaMICE applies the rule to the unvaccinated people in the whole target age range at the time of the campaign. The
#' coverage here is fixed before the model is run, so `z` is worked out for each single-year birth cohort: the share
#' without routine dose 1 (`routine_first`, counted from the year of age that contains `first_dose_age`, in which the
#' model gives it to the cohort's unvaccinated) times the share missed by the cohort's earlier campaigns. Repeated
#' campaigns therefore drive each cohort's unvaccinated share down to `never_reached`, and no further (unless a
#' campaign has more doses than reachable children). The fixed never-reached group agrees with Lessler et al. (PLoS Med
#' 2011;8:e1001110), who estimated that 7\% (Ghana), 23\% (Madagascar) and 31\% (Sierra Leone) of children were never
#' accessible to routine or campaign vaccination.
#'
#' `rule = "capped"` keeps the rule of the previous version, for sensitivity: coverage is capped at `max_coverage`
#' (0.9; post-campaign surveys find lower coverage than the administrative figures in 20 of 22 measles campaigns of
#' 2019-24, Danovaro-Holliday et al. Vaccines 2024;12:1257), children with no dose are reached at `zero_dose_reach`
#' (0.65) times the coverage of vaccinated children (Portnoy et al. Vaccine 2018;36:170-8: a mean 66\% of zero-dose
#' children reached in 14 countries), and later campaigns reach the same zero-dose children as earlier ones. With
#' `zero_dose_reach = NA` and `max_coverage = 0.996` it gives every stratum the same coverage, as up to 0.2.0.9000.
#'
#' @param sia Data frame of campaign coverage with columns `year`, `age` (single years) and `coverage` (proportion),
#'   or `NULL`.
#' @param rule `"dynamice"` (default) or `"capped"`.
#' @param never_reached Share of each cohort reached by campaigns only after everyone else (`rule = "dynamice"`):
#'   one number, or one per birth year named by year (see [never_reached_by_cohort()]).
#' @param zero_dose_reach Reach of children with no dose relative to vaccinated children (`rule = "capped"`). `NA`
#'   gives every stratum the capped coverage.
#' @param max_coverage Cap on campaign coverage (`rule = "capped"`).
#' @param routine_first Coverage (proportion) of routine dose 1 by year, named by year, or `NULL` (no routine dose).
#' @param first_dose_age Age (years) of routine dose 1: one value, or one per year named by year.
#' @param routine_second,second_dose_age,mcv2_reach Measles dose 2 reaching children without dose 1 (see
#'   [mcv2_reach_split()]): coverage of routine dose 2 by year and its age, like `routine_first` and `first_dose_age`,
#'   and the reach `u`. From the year of age that contains `second_dose_age`, the share without a routine dose is
#'   `1 - c1 - catchup` rather than `1 - c1`. Default `mcv2_reach = 0`, unused.
#'
#' @return `sia` with one row per year and age, `coverage` (after the cap of the rule), `coverage_vaccinated`, the
#'   share of the vaccinated strata each campaign vaccinates, and `coverage_zero_dose`, the share of the
#'   unvaccinated stratum.
#' @keywords internal
sia_stratum_coverage <- function(sia, rule = c("dynamice", "capped"), never_reached = 0.077,
                                 zero_dose_reach = 0.65, max_coverage = 0.9, routine_first = NULL,
                                 first_dose_age = 0.75, routine_second = NULL, second_dose_age = NULL,
                                 mcv2_reach = 0) {
  if (is.null(sia) || nrow(sia) == 0) return(sia)
  rule <- match.arg(rule)
  if (length(never_reached) < 1 || anyNA(never_reached) || any(never_reached < 0 | never_reached >= 1) ||
      (length(never_reached) > 1 && is.null(names(never_reached)))) {
    stop("sia_never_reached must be a number in [0, 1), or such numbers named by birth year")
  }
  if (length(zero_dose_reach) != 1 || (!is.na(zero_dose_reach) && (zero_dose_reach < 0 || zero_dose_reach > 1))) {
    stop("sia_zero_dose_reach must be NA or a single number between 0 and 1")
  }
  if (length(max_coverage) != 1 || is.na(max_coverage) || max_coverage <= 0 || max_coverage > 1) {
    stop("sia_max_coverage must be a single number in (0, 1]")
  }
  sia <- as.data.frame(sia)
  sia <- sia[!is.na(sia$coverage) & sia$coverage > 0, c("year", "age", "coverage"), drop = FALSE]
  if (nrow(sia) == 0) return(sia)
  sia <- stats::aggregate(coverage ~ year + age, data = sia, FUN = max)
  sia <- sia[order(sia$year, sia$age), ]

  if (rule == "dynamice") {
    # the packaged campaign coverage is capped at EPI50's 0.996 (data-raw/sia_campaigns.R), which marks more doses
    # than people
    sia$coverage[sia$coverage >= 0.996] <- 0.95
    # value of a by-year vector in a year (the nearest year outside its range)
    at_year <- function(x, yr) {
      if (length(x) == 1 && is.null(names(x))) return(x)
      yrs <- as.numeric(names(x))
      x[[which.min(abs(yrs - yr))]]
    }
    missed <- numeric(0)
    sia$coverage_vaccinated <- 0
    sia$coverage_zero_dose <- 0
    for (i in seq_len(nrow(sia))) {
      cohort <- sia$year[i] - sia$age[i]
      key <- as.character(cohort)
      h <- at_year(never_reached, cohort)
      routine <- 0
      if (!is.null(routine_first) && length(routine_first) > 0) {
        # the model gives routine dose 1 to the cohort's unvaccinated in the year of age that contains the dose age,
        # whatever the order of the campaign within that year, so it counts from that year of age
        dose_age <- at_year(first_dose_age, cohort)
        if (sia$age[i] >= floor(dose_age)) routine <- at_year(routine_first, cohort + floor(dose_age))
        if (mcv2_reach > 0 && !is.null(routine_second) && !is.null(second_dose_age)) {
          age2 <- at_year(second_dose_age, cohort)
          if (sia$age[i] >= floor(age2)) {
            routine <- mcv2_reach_split(routine, at_year(routine_second, cohort + floor(age2)), mcv2_reach)$any
          }
        }
      }
      before <- if (is.na(missed[key])) 1 else missed[[key]]
      z <- (1 - routine) * before
      c <- sia$coverage[i]
      if (z <= h) {
        zero <- 0
        vacc <- if (z < 1) c / (1 - z) else 0
      } else {
        zero <- c / (1 - h) * (z - h) / z
        vacc <- c / (1 - h)
      }
      sia$coverage_zero_dose[i] <- min(zero, 1)
      sia$coverage_vaccinated[i] <- min(vacc, 1)
      missed[key] <- before * (1 - sia$coverage_zero_dose[i])
    }
  } else {
    sia$coverage <- pmin(sia$coverage, max_coverage)
    sia$coverage_vaccinated <- sia$coverage
    if (is.na(zero_dose_reach)) {
      sia$coverage_zero_dose <- sia$coverage
    } else {
      reached <- numeric(0)
      sia$coverage_zero_dose <- 0
      for (i in seq_len(nrow(sia))) {
        cohort <- as.character(sia$year[i] - sia$age[i])
        before <- if (is.na(reached[cohort])) 0 else reached[[cohort]]
        after <- max(before, zero_dose_reach * sia$coverage[i])
        sia$coverage_zero_dose[i] <- if (before < 1) (after - before) / (1 - before) else 0
        reached[cohort] <- after
      }
    }
  }
  rownames(sia) <- NULL
  sia
}

#' Build the Vaccination Rate Array
#'
#' Converts routine coverage by dose and supplementary immunisation activity (SIA) coverage into the daily
#' vaccination probabilities the model uses, indexed by age group, the stratum people are vaccinated out of, risk
#' group and year.
#'
#' Routine doses are given in the model age group that contains the scheduled age, at the rate that makes the share
#' vaccinated on leaving that group equal to the reported coverage (see [coverage_to_daily_rate()]). With annual
#' cohort ageing (`annual_ageing = TRUE`, single years of age) a cohort reaches a scheduled age `s` in its calendar
#' year of age `floor(s)` for a share `1 - (s - floor(s))` of its members and in the next for the rest, so the dose is
#' split between those two age groups, each part at the coverage of the calendar year it reaches the age in, and the
#' rates are solved cohort by cohort so that the cohort's coverage of every dose reaches its target, with each dose
#' given only to holders of the one before (see [cohort_routine_rates()]). Doses are counted per person: each cohort
#' is offered the doses in force when it reaches their ages, and the k-th of them moves people from k - 1 to k doses
#' (a school booster for a cohort too old for a toddler booster that started the same year is its fourth dose); MCV1 at 9 months is given to a quarter of
#' the cohort in its year of birth and three quarters in the year after. Dose 1 moves
#' people out of the unvaccinated stratum. Dose `d > 1` moves people out of both strata of dose `d - 1`, at the rate
#' that reproduces the coverage of dose `d` among those who have had dose `d - 1`.
#'
#' An SIA is applied in its year at the rate that reaches its coverage within the year, in every stratum that can
#' still receive a dose. Its coverage by single year of age is averaged over the model age group, weighted by
#' population, before it is converted to a rate. Where `sia` has `coverage_zero_dose` and `coverage_vaccinated`
#' columns (see [sia_stratum_coverage()]), the unvaccinated and vaccinated strata take those coverages instead.
#'
#' @param routine_coverage Matrix from [routine_dose_coverage()].
#' @param dose_ages Matrix from [routine_dose_ages()].
#' @param sia Data frame of SIA coverage with columns `year`, `age` (single years) and `coverage` (proportion), and
#'   optionally `coverage_zero_dose` and `coverage_vaccinated`, or `NULL`.
#' @param years Model years.
#' @param n_vacc Number of vaccination strata.
#' @param population Matrix of population by year (rows) and single year of age (columns, 0 to 100).
#' @param aggregate_age,new_age_breaks Age structure of the model.
#' @param coverage_accuracy Multiplier on the odds of vaccination.
#' @param annual_ageing Logical; does the model age cohorts once a year (single years of age only)? Default `FALSE`.
#' @param mcv2_reach Measles only: how far dose 2 reaches children without dose 1, between 0 (default, dose 2 only
#'   after dose 1) and 1 (dose 2 independent of dose 1); see [mcv2_reach_split()]. Those reached are given one dose,
#'   out of the unvaccinated stratum, at the age of dose 2. With annual ageing the split uses the cohort's dose-1
#'   coverage and its dose-2 coverage in each of the two years it reaches the dose-2 age ([cohort_routine_rates()]);
#'   otherwise both of the same year, as the conditional rates are.
#'
#' @return A data frame with columns `dim1` (age group), `dim2` (stratum left), `dim3`, `dim4` (year index), `year`
#'   and `value` (daily probability), holding non-zero entries only.
#' @keywords internal
build_vaccination_rates <- function(routine_coverage, dose_ages, sia, years, n_vacc, population,
                                    aggregate_age, new_age_breaks, coverage_accuracy = 1, annual_ageing = FALSE,
                                    mcv2_reach = 0) {
  if (annual_ageing && aggregate_age) stop("annual ageing needs single years of age (aggregate_age = FALSE)")
  if (length(mcv2_reach) != 1 || is.na(mcv2_reach) || mcv2_reach < 0 || mcv2_reach > 1) {
    stop("mcv2_reach must be between 0 and 1")
  }

  n_doses <- ncol(routine_coverage)
  aging <- model_aging_rate(aggregate_age, new_age_breaks)
  if (aggregate_age) {
    breaks <- new_age_breaks
    breaks[length(breaks)] <- Inf
    group_of_age <- function(age) findInterval(pmin(age, 100), breaks)
    n_age <- length(breaks) - 1
  } else {
    group_of_age <- function(age) pmin(floor(age), 100) + 1
    n_age <- 101
    aging <- rep(aging, n_age)
  }

  rate <- array(0, dim = c(n_age, n_vacc, length(years)))

  # Routine doses
  strata_of <- function(d) if (d == 1) 1 else c(2 * d - 2, 2 * d - 1)
  reach <- mcv2_reach > 0 && n_doses >= 2
  if (!annual_ageing) {
    for (d in seq_len(n_doses)) {
      cov_d <- routine_coverage[, d]
      conditional <- if (d == 1) cov_d else ifelse(routine_coverage[, d - 1] > 0, pmin(cov_d / routine_coverage[, d - 1], 1), 0)
      if (reach && d == 2) {
        # dose 2 among those holding a dose on leaving its age group, catch-ups included
        split <- mcv2_reach_split(routine_coverage[, 1], cov_d, mcv2_reach)
        conditional <- ifelse(split$any > 0, pmin(split$two / split$any, 1), 0)
      }
      for (y in which(conditional > 0)) {
        g <- group_of_age(dose_ages[y, d])
        rate[g, strata_of(d), y] <- coverage_to_daily_rate(conditional[y], aging[g], coverage_accuracy)
      }
    }
    if (reach) {
      # dose 2 to those without dose 1, out of the unvaccinated stratum in the age group of dose 2: the share of those
      # entering it without a dose, or, where dose 1 is given in the same age group, the share with at least one dose
      split <- mcv2_reach_split(routine_coverage[, 1], routine_coverage[, 2], mcv2_reach)
      for (y in which(split$catchup > 0)) {
        g1 <- group_of_age(dose_ages[y, 1])
        g2 <- group_of_age(dose_ages[y, 2])
        target <- if (g1 == g2) split$any[y] else split$catchup[y] / (1 - routine_coverage[y, 1])
        rate[g2, 1, y] <- coverage_to_daily_rate(target, aging[g2], coverage_accuracy)
      }
    }
  } else if (n_doses > 0) {
    # cohort by cohort: a rate in age group a and year y reaches only the cohort born in y - a (see
    # cohort_routine_rates()); the coverage of each calendar year applies to the part of the cohort reaching the
    # scheduled age in it. Doses are counted per person: a cohort is offered the doses in force (coverage above 0)
    # when it reaches each dose's age, in age order, and the k-th dose it is offered moves people from k - 1 to k
    # doses, so a school booster given to a cohort that never had the toddler booster (it started later) is its
    # fourth dose, with the four-dose protection and waning
    cumulative <- routine_coverage
    cumulative[, 1] <- adjust_coverage_odds(routine_coverage[, 1], coverage_accuracy)
    if (n_doses > 1) for (d in 2:n_doses) {
      cond <- ifelse(routine_coverage[, d - 1] > 0, pmin(routine_coverage[, d] / routine_coverage[, d - 1], 1), 0)
      cumulative[, d] <- cumulative[, d - 1] * cond
    }
    row_of <- function(y) pmin(pmax(y - years[1] + 1, 1), length(years))
    memo <- list()
    max_group <- max(floor(dose_ages)) + 1
    for (b in (years[1] - max_group):years[length(years)]) {
      ages <- dose_ages[row_of(b), ]
      g0 <- floor(ages)
      targets <- rbind(cumulative[cbind(row_of(b + g0), seq_len(n_doses))],
                       cumulative[cbind(row_of(b + g0 + 1), seq_len(n_doses))])
      offered <- which(colSums(targets) > 0)
      if (!length(offered)) next
      targets <- targets[, offered, drop = FALSE]
      ages <- ages[offered]
      catchup <- NULL
      if (reach && length(offered) >= 2 && all(offered[1:2] == 1:2)) {
        # dose 2 split between dose-1 holders and the rest by the cohort's own dose-1 coverage
        f1 <- ages[1] - floor(ages[1])
        split <- mcv2_reach_split((1 - f1) * targets[1, 1] + f1 * targets[2, 1], targets[, 2], mcv2_reach)
        targets[, 2] <- split$two
        catchup <- split$catchup
      }
      key <- paste(c(signif(targets, 10), ages, if (!is.null(catchup)) signif(catchup, 10)), collapse = ";")
      if (is.null(memo[[key]])) {
        memo[[key]] <- if (is.null(catchup)) cohort_routine_rates(targets, ages) else
          cohort_routine_rates(targets, ages, catchup = catchup, catchup_age = ages[2])
      }
      r <- memo[[key]]
      n_off <- length(offered)
      for (a in seq_len(nrow(r)) - 1) {
        y <- b + a - years[1] + 1
        if (y < 1 || y > length(years) || a + 1 > n_age) next
        for (d in which(r[a + 1, seq_len(n_off)] > 0)) rate[a + 1, strata_of(d), y] <- r[a + 1, d]
        if (ncol(r) > n_off && r[a + 1, n_off + 1] > 0) {
          rate[a + 1, 1, y] <- 1 - (1 - rate[a + 1, 1, y]) * (1 - r[a + 1, n_off + 1])
        }
      }
    }
  }

  # Supplementary immunisation activities
  if (!is.null(sia) && nrow(sia) > 0) {
    sia <- as.data.frame(sia)
    sia <- sia[!is.na(sia$coverage) & sia$coverage > 0 & sia$year %in% years & sia$age >= 0, , drop = FALSE]
    eligible <- seq_len(max(n_vacc - 2, 1))
    for (yr in unique(sia$year)) {
      y <- match(yr, years)
      this <- sia[sia$year == yr, , drop = FALSE]
      pop <- population[min(y, nrow(population)), ]
      groups <- group_of_age(0:100)
      daily <- function(coverage) {
        by_age <- rep(0, 101)
        cov_age <- tapply(coverage, pmin(this$age, 100), max)
        by_age[as.integer(names(cov_age)) + 1] <- adjust_coverage_odds(as.numeric(cov_age), coverage_accuracy)
        coverage_group <- tapply(by_age * pop, groups, sum) / pmax(tapply(pop, groups, sum), 1e-12)
        1 - (1 - pmin(coverage_group, 0.99))^(1 / 365)
      }
      daily_group <- daily(if ("coverage_vaccinated" %in% names(this)) this$coverage_vaccinated else this$coverage)
      daily_zero <- if ("coverage_zero_dose" %in% names(this)) daily(this$coverage_zero_dose) else daily_group
      for (g in unique(groups)) {
        k <- as.character(g)
        p <- c(daily_zero[[k]], rep(daily_group[[k]], length(eligible) - 1))
        rate[g, eligible, y] <- 1 - (1 - rate[g, eligible, y]) * (1 - p)
      }
    }
  }

  idx <- which(rate > 0, arr.ind = TRUE)
  data.frame(
    dim1 = idx[, 1],
    dim2 = idx[, 2],
    dim3 = rep(1, nrow(idx)),
    dim4 = idx[, 3],
    year = years[idx[, 3]],
    value = rate[idx]
  )
}

#' DTP Booster Doses from the WHO Schedule
#'
#' Finds the booster doses of diphtheria- or pertussis-containing vaccine in a country's routine schedule, so that the
#' model can give them as doses 4, 5 and 6 after the three-dose primary series.
#'
#' The schedule is the latest one in the data for the country. Every diphtheria-containing product counts (infant
#' combinations, DT, the school-age Td and Tdap boosters), except doses for adults, pregnant women, travellers or
#' catch-up. The first three distinct ages are the primary series, and each later distinct age before 18 years is a
#' booster, up to three. A booster protects against pertussis only if a product given at that age contains pertussis
#' antigen (DTwP, DTaP, Tdap): a school-age Td booster boosts diphtheria but not pertussis.
#'
#' WHO reports booster coverage as the 4th, 5th and 6th diphtheria-containing dose, so the `coverage_dose` of each
#' booster is its rank among the diphtheria boosters (4, 5 or 6), whichever disease is modelled. Many countries with
#' boosters in their schedule report no coverage for some or all of them (France, Austria and Ireland report none;
#' the United States, Finland and Germany only the 4th). Such a booster is kept and flagged
#' (`coverage_reported = FALSE`), and [backfill_booster_coverage()] gives it 0.95 times the coverage of the dose
#' before it. Up to 0.2.0.9000 these boosters were left out, which is the same as assuming
#' nobody received them.
#'
#' @param vaccination_schedule WHO schedule data (all countries or one).
#' @param iso Country code.
#' @param disease `"diphtheria"` or `"pertussis"`.
#'
#' @param routine_vaccination WHO routine coverage data, used to flag boosters without coverage. `NULL` takes every
#'   booster as reported.
#'
#' @return A data frame with one row per modelled booster: `dose` (4, 5, 6), `age` (years), `pertussis` (logical),
#'   `coverage_dose`, `vaccine_codes` and `coverage_reported` (does WHO report coverage of `coverage_dose` for the
#'   country). Zero rows if the schedule has no boosters.
#' @keywords internal
dtp_booster_schedule <- function(vaccination_schedule, iso, disease, routine_vaccination = NULL) {
  none <- data.frame(dose = integer(0), age = numeric(0), pertussis = logical(0), coverage_dose = integer(0),
                     vaccine_codes = character(0), coverage_reported = logical(0))
  s <- as.data.frame(vaccination_schedule)
  if (!all(c("iso3", "year", "vaccine_code", "age_administered") %in% names(s))) return(none)
  s <- s[s$iso3 == iso & !is.na(s$age_administered) & grepl("^(DT|TD|DIP)", s$vaccine_code), , drop = FALSE]
  s <- s[!grepl("ADULT|CATCHUP|PREG|TRAVEL", paste(s$target_pop, s$target_pop_description), ignore.case = TRUE) &
           !grepl("contact", s$age_administered), , drop = FALSE]
  if (nrow(s) == 0) return(none)
  s <- s[s$year == max(s$year), , drop = FALSE]
  s$age_years <- parse_schedule_age(s$age_administered)
  s <- resolve_relative_schedule_ages(s)
  s <- s[!is.na(s$age_years) & s$age_years < 18, , drop = FALSE]
  ages <- sort(unique(round(s$age_years, 3)))
  if (length(ages) <= 3) return(none)

  boosters <- utils::head(ages[-(1:3)], 3)
  out <- data.frame(
    age = boosters,
    pertussis = vapply(boosters, function(a) any(grepl("AP|WP", s$vaccine_code[round(s$age_years, 3) == a])), logical(1)),
    coverage_dose = 3L + seq_along(boosters),
    vaccine_codes = vapply(boosters, function(a) paste(unique(s$vaccine_code[round(s$age_years, 3) == a]), collapse = ";"),
                           character(1))
  )
  if (identical(tolower(disease), "pertussis")) out <- out[out$pertussis, , drop = FALSE]
  if (nrow(out) == 0) return(none)
  out$coverage_reported <- TRUE
  rv <- as.data.frame(routine_vaccination)
  if (nrow(rv) && all(c("iso3", "vaccine", "coverage") %in% names(rv))) {
    reported <- unique(rv$vaccine[rv$iso3 == iso & !is.na(rv$coverage) & rv$coverage > 0])
    out$coverage_reported <- paste0("DIPHCV", out$coverage_dose) %in% reported
  }
  out$dose <- 3L + seq_len(nrow(out))
  out[, c("dose", "age", "pertussis", "coverage_dose", "vaccine_codes", "coverage_reported")]
}

#' Coverage of DTP Booster Doses
#'
#' WHO booster coverage (the 4th to 6th diphtheria-containing doses) only starts in 2018. Before the first year with
#' data, each booster's coverage is taken as the same share of DTP3 coverage as in its first years with data (the
#' mean over up to three years), from `booster_since` on, and zero before that. This keeps a booster that was already
#' routine in 2018 for the earlier cohorts that serosurveys sample. Where a booster was introduced recently, set
#' `booster_since` to its introduction year, or give coverage directly with `custom_routine_vaccination`.
#'
#' A booster in the schedule for which WHO reports no coverage (`reported = FALSE`, see [dtp_booster_schedule()])
#' takes `unreported_share` (0.95) of the coverage of the dose before it from `booster_since` on: where WHO does
#' report booster coverage (2018 onwards), it is a median 94-96\% of DTP3 coverage (interquartile range about
#' 81-100\%).
#'
#' @param routine_coverage Matrix from [routine_dose_coverage()] (proportions; doses 1 to 3 then the boosters).
#' @param years Model years.
#' @param booster_since First year in which boosters can be given before their coverage data start: one year for
#'   every booster, or one per booster (doses 4 onwards, in order).
#' @param reported Logical, one per booster: does WHO report its coverage? Default `TRUE` for all.
#' @param unreported_share Coverage of a booster without reported coverage, as a share of the dose before it.
#'
#' @return `routine_coverage` with booster coverage filled in before its data, and no dose above the one before it.
#' @keywords internal
backfill_booster_coverage <- function(routine_coverage, years, booster_since = 1980, reported = TRUE,
                                      unreported_share = 0.95) {
  last <- attr(routine_coverage, "last_data_year")
  n_doses <- ncol(routine_coverage)
  if (n_doses <= 3) return(routine_coverage)
  booster_since <- rep_len(booster_since, n_doses - 3)
  reported <- rep_len(reported, n_doses - 3)
  for (d in 4:n_doses) {
    if (!reported[d - 3]) {
      routine_coverage[, d] <- ifelse(years >= booster_since[d - 3], unreported_share * routine_coverage[, d - 1], 0)
      next
    }
    with_data <- which(routine_coverage[, d] > 0 & routine_coverage[, 3] > 0)
    if (!length(with_data)) next
    first <- with_data[seq_len(min(3, length(with_data)))]
    share <- mean(routine_coverage[first, d] / routine_coverage[first, 3])
    before <- seq_len(min(with_data) - 1)
    before <- before[years[before] >= booster_since[d - 3]]
    routine_coverage[before, d] <- pmin(share * routine_coverage[before, 3], routine_coverage[before, d - 1])
  }
  for (d in 2:n_doses) routine_coverage[, d] <- pmin(routine_coverage[, d], routine_coverage[, d - 1])
  attr(routine_coverage, "last_data_year") <- last
  routine_coverage
}

#' Start Year of Each DTP Booster
#'
#' Booster coverage before WHO's data start in 2018 is back-filled from a start year (see
#' [backfill_booster_coverage()]). With `booster_since = "history"` each booster takes the documented start year in
#' [dtp_booster_history] for the disease, country and its scheduled age (for example the United Kingdom's preschool
#' pertussis booster from 2001, Sweden's from 2007). A booster without a documented year starts in `default_year`
#' (1980) in high- and upper-middle-income countries, and in low- and lower-middle-income countries in the first
#' year with reported coverage of that booster (of any booster of the country if it has none reported; 2018, the
#' first year of WHO's booster coverage data, if the country reports none). Most low- and lower-middle-income
#' countries added the second-year, school-entry and adolescent boosters after 2005, and WHO recommended all three
#' only in 2017 (WHO, Wkly Epidemiol Rec 2017;92:417-36), so a 1980 start gave school-age Td at DTP3 coverage to
#' cohorts that never had it. A number gives every booster that year, as before. A history row with `year_type`
#' `"at_or_before"` (a year by which the booster was given, as from WHO's introduction flags, which start in 2002) only
#' moves the default year earlier.
#'
#' @param boosters Output of [dtp_booster_schedule()].
#' @param iso Country code.
#' @param disease Disease name.
#' @param booster_since `"history"` or a year.
#' @param history Booster history table. Default [dtp_booster_history].
#' @param default_year Year used where the history has no row, in high- and upper-middle-income countries. Default
#'   1980.
#' @param routine_vaccination WHO routine coverage data, for the first year of reported booster coverage.
#'
#' @return One start year per booster.
#' @keywords internal
booster_start_years <- function(boosters, iso, disease, booster_since = "history",
                                history = PREVAIL::dtp_booster_history, default_year = 1980,
                                routine_vaccination = PREVAIL::WHO_vaccination_routine) {
  n <- if (is.null(boosters)) 0 else nrow(boosters)
  if (is.numeric(booster_since)) return(rep_len(booster_since, n))
  if (!identical(booster_since, "history")) stop("booster_since must be \"history\" or a year")
  h <- as.data.frame(history)
  h <- h[h$iso3 == iso & tolower(h$disease) == tolower(disease), , drop = FALSE]
  if (country_region_income(iso)$income %in% c("LIC", "LMIC")) {
    rv <- as.data.frame(routine_vaccination)
    rv <- rv[rv$iso3 == iso & grepl("^DIPHCV[4-6]$", rv$vaccine) & !is.na(rv$coverage) & rv$coverage > 0, ,
             drop = FALSE]
    first_any <- if (nrow(rv)) min(rv$year) else 2018
    fallback <- vapply(seq_len(n), function(i) {
      y <- rv$year[rv$vaccine == paste0("DIPHCV", boosters$coverage_dose[i])]
      if (length(y)) min(y) else first_any
    }, numeric(1))
  } else {
    fallback <- rep(default_year, n)
  }
  if (!"year_type" %in% names(h)) h$year_type <- rep("introduction", nrow(h))
  vapply(seq_len(n), function(i) {
    match_age <- boosters$age[i] >= h$age_min & boosters$age[i] <= h$age_max
    known <- h$from_year[match_age & h$year_type != "at_or_before"]
    # "at_or_before": given by that year, start unknown, so it only moves the default earlier
    by <- h$from_year[match_age & h$year_type == "at_or_before"]
    if (length(known)) min(known) else if (length(by)) min(c(by, fallback[i])) else fallback[i]
  }, numeric(1))
}

#' Whole-Cell or Acellular Pertussis Vaccine
#'
#' Reads the type of pertussis vaccine used for the primary series from a country's latest WHO schedule: whole-cell
#' if any infant DTP product given in the first year of life is whole-cell (DTwP), acellular otherwise. The schedule
#' data are one recent snapshot, so the type found is applied to every year; many high-income countries used
#' whole-cell vaccine before moving to acellular in the 1990s and 2000s.
#'
#' @param vaccination_schedule WHO schedule data.
#' @param iso Country code.
#' @return `"whole_cell"` or `"acellular"`.
#' @keywords internal
pertussis_vaccine_type <- function(vaccination_schedule, iso) {
  s <- as.data.frame(vaccination_schedule)
  if (!all(c("iso3", "year", "vaccine_code", "age_administered") %in% names(s))) return("acellular")
  s <- s[s$iso3 == iso & grepl("^DT", s$vaccine_code), , drop = FALSE]
  if (nrow(s)) s <- s[s$year == max(s$year), , drop = FALSE]
  infant <- s[!is.na(parse_schedule_age(s$age_administered)) & parse_schedule_age(s$age_administered) < 1, , drop = FALSE]
  if (any(grepl("WP", infant$vaccine_code))) "whole_cell" else "acellular"
}

#' Use the Whole-Cell or Acellular Pertussis Rows of the Vaccine Table
#'
#' The vaccine parameter table's pertussis rows tagged `DTP` come from studies of acellular vaccine (Witt et al. 2012,
#' Klein et al. 2012). Rows tagged `DTwP` replace them for whole-cell vaccine (the primary series and, since the 2026
#' tables, the booster). Rows for other vaccines (including custom rows) are left as they are.
#'
#' @param vaccine_parameters Vaccine parameter table for pertussis.
#' @param type `"acellular"` or `"whole_cell"`.
#' @return The table with one set of primary-series rows.
#' @keywords internal
select_pertussis_vaccine <- function(vaccine_parameters, type = c("acellular", "whole_cell")) {
  type <- match.arg(type)
  vp <- as.data.frame(vaccine_parameters)
  wp <- vp$vaccine == "DTwP"
  if (type == "whole_cell" && any(wp)) {
    vp <- vp[!(vp$vaccine == "DTP" & vp$dose %in% vp$dose[wp]), , drop = FALSE]
  } else {
    vp <- vp[!wp, , drop = FALSE]
  }
  vp
}

#' Measles Dose-1 Protection by Age at MCV1
#'
#' The vaccine table has two first-dose rows: MCV1 given at 9-11 months (protection 0.85) and at 12 months or later
#' (0.93). This keeps the row for the country's scheduled MCV1 age. Tables with one first-dose row are returned as
#' they are.
#'
#' @param vaccine_parameters Vaccine parameter table for measles.
#' @param mcv1_age Scheduled age of MCV1 in years.
#' @return The table with one set of dose-1 rows.
#' @keywords internal
select_measles_dose1 <- function(vaccine_parameters, mcv1_age) {
  vp <- as.data.frame(vaccine_parameters)
  rows <- grepl("^MCV1 ", vp$vaccine)
  if (!any(rows)) return(vp)
  keep <- if (!is.na(mcv1_age) && mcv1_age < 1) "MCV1 9-11 months" else "MCV1 12+ months"
  vp[!rows | vp$vaccine == keep, , drop = FALSE]
}

#' Pertussis Vaccine Type of a Dose
#'
#' Whole-cell before the country's switch to acellular vaccine for infants ([pertussis_ap_history]); from then on (and
#' in every year where no switch year is documented) a booster takes the type of the product in the schedule where it
#' names one (DTaP and Tdap are acellular), and every other dose the country's current type.
#'
#' @param dose Dose number (4 onwards are boosters).
#' @param year Year the dose was given.
#' @param switch_year First year of acellular infant vaccine, or `NULL`/`NA` if not documented.
#' @param booster_codes Vaccine codes of the boosters in the schedule (doses 4 onwards).
#' @param current Current type, `"ap"` or `"wp"`.
#' @return `"ap"` or `"wp"`.
#' @keywords internal
pertussis_dose_type <- function(dose, year, switch_year, booster_codes, current) {
  if (length(switch_year) && !is.na(switch_year[1]) && year < switch_year[1]) return("wp")
  if (dose > 3 && dose - 3 <= length(booster_codes)) {
    codes <- booster_codes[dose - 3]
    if (grepl("AP", codes) && !grepl("WP", codes)) return("ap")
    if (grepl("WP", codes) && !grepl("AP", codes)) return("wp")
  }
  current
}

#' Pertussis Protection and Waning by Birth Cohort
#'
#' Whole-cell and acellular vaccine differ in protection and above all in how long it lasts (whole-cell 8 + 16 years,
#' acellular 4 + 8), and many countries switched from one to the other (China from 2007), so cohorts primed with
#' whole-cell vaccine keep whole-cell waning for life. The model's strata are by dose, not by vaccine, so protection
#' and waning are given by age group and stratum and recomputed each year: the people of age `a` in stratum of dose `d`
#' in year `Y` were born in `Y - a` and had dose `d` in `Y - a` (primary doses) or `Y - a + floor(age of the booster)`
#' (see [pertussis_dose_type()]). Up to 0.2.0.9000 every cohort took the type of the country's current schedule.
#'
#' @param cohort Element `history$pertussis_cohort` of the parameter list: the strata of both vaccines (`ap`, `wp`,
#'   from [vaccine_strata_parameters()]), `switch_year`, `booster_codes`, `booster_ages`, `current` and `ages` (lower
#'   age of each age group).
#' @param year Calendar year.
#' @param n_risk Number of risk groups.
#' @return A list with `age_vaccination_beta_modifier` (age by stratum by risk group), `short_term_waning` and
#'   `long_term_waning` (age by stratum, daily probabilities).
#' @keywords internal
pertussis_cohort_arrays <- function(cohort, year, n_risk = 1) {
  ages <- cohort$ages
  n_age <- length(ages)
  n_vacc <- length(cohort$ap$protection)
  prot <- short <- long <- matrix(0, n_age, n_vacc)
  for (v in seq_len(n_vacc)[-1]) {
    d <- v %/% 2
    given <- if (d <= 3) year - ages else year - ages + floor(cohort$booster_ages[d - 3])
    type <- vapply(given, function(y) pertussis_dose_type(d, y, cohort$switch_year, cohort$booster_codes,
                                                          cohort$current), character(1))
    pick <- function(field) ifelse(type == "wp", cohort$wp[[field]][v], cohort$ap[[field]][v])
    prot[, v] <- pick("protection")
    short[, v] <- pick("short_term_waning")
    long[, v] <- pick("long_term_waning")
  }
  list(age_vaccination_beta_modifier = array(prot, dim = c(n_age, n_vacc, n_risk)),
       short_term_waning = short, long_term_waning = long)
}
