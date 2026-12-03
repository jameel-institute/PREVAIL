#' Format Case and Vaccination Parameters for Model Input (Including Pre-1980)
#'
#' Wrapper function that prepares all time-varying parameters for use in an age-, vaccine-,
#' and risk-structured infectious disease model, including extrapolated vaccination coverage
#' prior to 1980 if available.
#'
#' @param demog_data Output list from `process_demography()`.
#' @param processed_vaccination Data frame of routine vaccine coverage.
#' @param processed_vaccination_sia Data frame of SIA coverage.
#' @param processed_case WHO case reports processed for the country of interest (years with cases).
#' @param vaccination_schedule Full WHO vaccine schedule data frame.
#' @param vaccination_pre1980 No longer used (the back-fill uses [vaccination_pre1980_doc]); kept so that calls do not change.
#' @param vaccine_parameters Data frame of vaccination parameters.
#' @param disease_parameters Data frame of disease parameters.
#' @param custom_routine_vaccination Data frame or NA indicating custom routine vaccination.
#' @param custom_sia_vaccination Data frame or NA indicating custom sia vaccination.
#' @param disease Disease name. If `NULL` it is taken from the case data.
#' @param R0 Basic reproduction number while transmission is on.
#' @param processed_case_reports WHO case reports including years with zero cases. Defaults to `processed_case`.
#' @param transmission_history,circulation_threshold,reporting_fraction,seed_floor Passed to
#'   [build_transmission_history()].
#' @param coverage_accuracy,backfill_odds,dtp3_odds Odds multipliers on routine coverage; see
#'   [adjust_routine_coverage()].
#' @param sia_never_reached_mix Mix `u` between `sia_never_reached` and 1 - DTP1; see [never_reached_by_cohort()].
#' @param mcv2_reach Measles only: how far dose 2 reaches children without dose 1 (0 to 1); see
#'   [mcv2_reach_split()]. Here it only tells the campaign rule ([sia_stratum_coverage()]) who has no routine dose.
#' @param introduction_years Table of documented introduction years, like [vaccination_introduction_years], used by
#'   the pre-1980 back-fill ([backfill_pre1980_coverage()]).
#' @param routine_vaccination WHO routine coverage (for DTP1 in [never_reached_by_cohort()]).
#' @param pertussis_tables For pertussis typed by birth cohort, the vaccine tables of both vaccines (`acellular`,
#'   `whole_cell`, from [select_pertussis_vaccine()]), else `NULL`.
#' @param pertussis_current The type in the current schedule, `"ap"` or `"wp"`.
#' @param ap_switch_year First year of acellular infant vaccine, or `NA`.
#' @param ap_protection_odds Odds multiplier on acellular pertussis protection (short- and long-term).
#' @param vaccine_waning Passed to [resolve_vaccine_waning()].
#' @param boosters DTP booster doses from [dtp_booster_schedule()], or `NULL`. They are doses 4 onwards, given at
#'   their scheduled age, with coverage filled in before 2018 by [backfill_booster_coverage()].
#' @param booster_since Passed to [backfill_booster_coverage()].
#' @param vaccine_duration_scale,long_term_protection_odds Passed to [vaccine_strata_parameters()].
#' @param sia_reach,sia_never_reached,sia_zero_dose_reach,sia_max_coverage Passed to [sia_stratum_coverage()] as
#'   `rule`, `never_reached`, `zero_dose_reach` and `max_coverage`.
#' @param infection_immunity_years Mean duration of infection-derived immunity in years (`Inf` for lifelong), or
#'   `NULL` (default) for the disease parameter table's `natural immunity waning period`.
#'
#' @return A named list of parameters including the routine coverage and dose ages, SIA coverage, protection and
#'   waning by stratum, the time-varying R0 and the seeding inputs.
#'
#' @importFrom data.table data.table setDT rbindlist
#' @importFrom stats setNames
#' @keywords internal
case_vaccine_to_param <- function(
    demog_data,
    processed_vaccination,
    processed_vaccination_sia,
    processed_case,
    vaccination_schedule,
    vaccination_pre1980,
    vaccine_parameters,
    disease_parameters,
    custom_routine_vaccination = NA,
    custom_sia_vaccination = NA,
    disease = NULL,
    R0 = 1,
    processed_case_reports = processed_case,
    transmission_history = "circulating_years",
    circulation_threshold = 2,
    reporting_fraction = 1,
    seed_floor = 10,
    coverage_accuracy = 1,
    vaccine_waning = "default",
    boosters = NULL,
    booster_since = 1980,
    vaccine_duration_scale = 1,
    long_term_protection_odds = 1,
    infection_immunity_years = NULL,
    sia_reach = "dynamice",
    sia_never_reached = 0.077,
    sia_zero_dose_reach = 0.65,
    sia_max_coverage = 0.9,
    backfill_odds = 1,
    dtp3_odds = NULL,
    sia_never_reached_mix = 0,
    mcv2_reach = 0,
    introduction_years = PREVAIL::vaccination_introduction_years,
    routine_vaccination = PREVAIL::WHO_vaccination_routine,
    pertussis_tables = NULL,
    pertussis_current = NA_character_,
    ap_switch_year = NA_real_,
    ap_protection_odds = 1
) {

  iso <- demog_data$input_data$iso
  n_age <- demog_data$input_data$n_age
  n_vacc <- demog_data$input_data$n_vacc
  n_doses <- (n_vacc - 1) / 2
  years <- demog_data$input_data$year_start:demog_data$input_data$year_end
  if (is.null(disease)) disease <- tolower(unique(processed_case$disease_description)[1])
  custom_routine <- !all(is.na(custom_routine_vaccination))

  # Use data.table for combined extraction
  vaccination_sources <- c(
    disease,
    processed_case$disease_description,
    processed_vaccination_sia$vaccination_name,
    processed_vaccination_sia$disease,
    processed_vaccination$vaccine,
    processed_vaccination$vaccine_description
  )

  vaccination_type <- paste(unique(stats::na.omit(vaccination_sources)), collapse = "|")

  if (grepl("Diphtheria|Pertussis", vaccination_type, ignore.case = TRUE)) {
    vaccination_type <- paste0(vaccination_type, "|DTPCV1|DTPCV3|DTaP|DT|DTwP")
  }

  # First year with reported (WUENIC) coverage of dose 1: coverage accuracy applies from then on, the back-fill
  # multiplier before it
  pv_reported <- as.data.frame(processed_vaccination)
  pv_reported <- pv_reported[!is.na(pv_reported$coverage) & pv_reported$coverage > 0 &
                               !is.na(pv_reported$dose_order) & pv_reported$dose_order == 1, , drop = FALSE]
  first_report_year <- if (nrow(pv_reported)) min(pv_reported$year) else Inf

  # Expand routine coverage pre-1980
  if (!custom_routine) {
    processed_vaccination <- expand_routine_coverage(
      data.table::as.data.table(processed_vaccination),
      disease = disease,
      iso = iso,
      year_start = demog_data$input_data$year_start,
      introduction_years = introduction_years
    )
  }

  # ---- Routine coverage and age by dose ----
  schedule <- filter_vaccine_schedule(vaccination_schedule, vaccination_type, iso)
  routine_coverage <- routine_dose_coverage(processed_vaccination, n_doses, years, percent = !custom_routine)
  dose_ages <- routine_dose_ages(schedule, n_doses, years)
  if (tolower(disease) == "measles") vaccine_parameters <- select_measles_dose1(vaccine_parameters, dose_ages[nrow(dose_ages), 1])
  if (!is.null(boosters) && nrow(boosters) > 0) {
    reported <- if ("coverage_reported" %in% names(boosters)) boosters$coverage_reported else TRUE
    routine_coverage <- backfill_booster_coverage(routine_coverage, years, booster_since, reported)
    dose_ages[, boosters$dose] <- rep(boosters$age, each = nrow(dose_ages))
  }

  # custom routine data give the age of each dose directly
  if (custom_routine && "age" %in% names(processed_vaccination)) {
    pv <- as.data.frame(processed_vaccination)
    for (d in seq_len(n_doses)) {
      ages_d <- suppressWarnings(as.numeric(pv$age[pv$dose_order == d]))
      if (length(ages_d) && any(!is.na(ages_d))) dose_ages[, d] <- min(ages_d, na.rm = TRUE)
    }
  }

  # ---- Coverage as it is taken to be: accuracy, back-fill and DTP3 multipliers ----
  routine_true <- adjust_routine_coverage(routine_coverage, years, disease = disease,
                                          coverage_accuracy = coverage_accuracy, backfill_odds = backfill_odds,
                                          first_report_year = first_report_year, dtp3_odds = dtp3_odds)

  # ---- Supplementary immunisation activities ----
  sia <- if (nrow(processed_vaccination_sia) > 0) {
    never <- if (is.null(sia_never_reached_mix) || sia_never_reached_mix == 0) sia_never_reached else
      never_reached_by_cohort(iso, years, mix = sia_never_reached_mix, base = sia_never_reached,
                              routine_vaccination = routine_vaccination)
    # the campaign rule sees routine dose 1 as the model gives it (after the accuracy multiplier)
    sia_stratum_coverage(as.data.frame(processed_vaccination_sia)[, c("year", "age", "coverage")],
                         rule = sia_reach, never_reached = never,
                         zero_dose_reach = sia_zero_dose_reach, max_coverage = sia_max_coverage,
                         routine_first = stats::setNames(routine_true[, 1], years),
                         first_dose_age = stats::setNames(dose_ages[, 1], years),
                         routine_second = if (n_doses >= 2) stats::setNames(routine_true[, 2], years),
                         second_dose_age = if (n_doses >= 2) stats::setNames(dose_ages[, 2], years),
                         mcv2_reach = if (n_doses >= 2) mcv2_reach else 0)
  } else {
    NULL
  }

  # ---- Protection and waning by stratum ----
  strata <- vaccine_strata_parameters(
    vaccine_parameters = vaccine_parameters,
    n_vacc = n_vacc,
    vaccine_waning = resolve_vaccine_waning(vaccine_waning, disease),
    n_primary = if (tolower(disease) %in% c("diphtheria", "pertussis")) 3 else NULL,
    duration_scale = vaccine_duration_scale,
    long_term_protection_odds = long_term_protection_odds
  )

  # pertussis: acellular protection odds multiplier, and both vaccines' strata for typing by birth cohort
  aP_odds <- function(st) {
    st$protection[-1] <- adjust_coverage_odds(st$protection[-1], ap_protection_odds, max_coverage = 1)
    if (nrow(st$table)) {
      st$table$short_term_protection <- adjust_coverage_odds(st$table$short_term_protection, ap_protection_odds, 1)
      st$table$long_term_protection <- adjust_coverage_odds(st$table$long_term_protection, ap_protection_odds, 1)
    }
    st
  }
  strata_for <- function(vp) vaccine_strata_parameters(
    vaccine_parameters = vp, n_vacc = n_vacc, vaccine_waning = resolve_vaccine_waning(vaccine_waning, disease),
    n_primary = 3, duration_scale = vaccine_duration_scale, long_term_protection_odds = long_term_protection_odds)
  pertussis_cohort <- NULL
  if (tolower(disease) == "pertussis") {
    if (identical(pertussis_current, "ap")) strata <- aP_odds(strata)
    if (!is.null(pertussis_tables)) {
      pertussis_cohort <- list(ap = aP_odds(strata_for(pertussis_tables$acellular)),
                               wp = strata_for(pertussis_tables$whole_cell),
                               switch_year = ap_switch_year, current = pertussis_current,
                               booster_codes = if (is.null(boosters)) character(0) else boosters$vaccine_codes,
                               booster_ages = if (is.null(boosters)) numeric(0) else boosters$age)
    }
  }

  age_vaccination_beta_modifier <- base::expand.grid(
    dim1 = seq_len(n_age),
    dim2 = seq_len(n_vacc)[-1],
    dim3 = 1
  )
  age_vaccination_beta_modifier$value <- strata$protection[age_vaccination_beta_modifier$dim2]

  # ---- Natural Immunity Waning ----
  nat_waning <- disease_parameters %>%
    dplyr::filter(grepl("natural immunity", parameter)) %>%
    dplyr::mutate(mean = gsub("lifelong", 0, mean)) %>%
    dplyr::pull(mean) %>%
    tidyr::replace_na(0) %>%
    base::gsub("NA", 0, .) %>%
    base::as.numeric() * 365
  if (!is.null(infection_immunity_years)) {
    if (length(infection_immunity_years) != 1 || is.na(infection_immunity_years) || infection_immunity_years <= 0) {
      stop("infection_immunity_years must be a single positive number (Inf for lifelong)")
    }
    # 0 is the model's code for no waning
    nat_waning <- if (is.infinite(infection_immunity_years)) 0 else infection_immunity_years * 365
  }

  # ---- Transmission and seeding ----
  history <- build_transmission_history(
    case_reports = processed_case_reports,
    population = demog_data$population_data,
    years = years,
    R0 = R0,
    disease = disease,
    transmission_history = transmission_history,
    circulation_threshold = circulation_threshold,
    reporting_fraction = reporting_fraction,
    seed_floor = seed_floor
  )

  list(
    tt_vaccination = seq_along(years) - 1,
    routine_coverage = routine_coverage,
    routine_coverage_true = routine_true,
    first_report_year = first_report_year,
    dose_ages = dose_ages,
    sia = sia,
    coverage_accuracy = coverage_accuracy,
    vaccine_strata = strata,
    pertussis_cohort = pertussis_cohort,
    tt_seeded = history$tt_seeded,
    nat_waning = nat_waning,
    age_vaccination_beta_modifier = age_vaccination_beta_modifier,
    seed_data = history$seed_data,
    R0 = history$R0,
    tt_R0 = history$tt_R0,
    transmission_history = transmission_history,
    transmission_summary = history$summary
  )
}
