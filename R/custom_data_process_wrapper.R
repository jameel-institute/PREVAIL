#' custom_data_process_wrapper
#'
#' Load, Process, and Optionally Override All Model Input Data
#'
#' This wrapper function loads internal datasets and processes them into structured model input
#' parameters for a specified country, disease, and vaccine. Compared to \code{data_load_process_wrapper},
#' this function allows users to override any internal demographic, vaccination, or disease dataset
#' with a custom data frame provided through the \code{custom_*} arguments. All data are formatted
#' appropriately for use in the dynamic transmission model within PREVAIL.
#'
#' Any \code{custom_*} argument can be used to override the corresponding internal dataset
#' with a user-supplied data frame. If provided (not NA), these inputs are reformatted as needed
#' and replace the matching internal dataset for this model run.
#'
#' @param iso A 3-letter ISO country code identifying the country for analysis (e.g., "ETH" for Ethiopia).
#' @param disease A character string specifying the disease of interest (e.g., "measles", "diphtheria", "pertussis").
#' @param R0 The basic reproduction number while transmission is on (a single number).
#' @param cfr_off Logical; Sets the CFR to zero. Used when calculating current susceptibility as prior mortality rates will already include disease specific mortality.
#' @param year_start Optional numeric value specifying the first year of the simulation window. Default ("") uses the earliest available data year.
#' @param year_end Optional numeric value specifying the last year of the simulation window. Default ("") uses the latest available data year.
#' @param WHO_seed_switch Deprecated. `FALSE` (transmission throughout, as in 0.1.0) is now
#'   `transmission_history = "circulating_years"` with `circulation_threshold = 0`, and gives a warning.
#' @param aggregate_age Logical; aggregate data from single-year age groups into custom intervals (default TRUE).
#' @param new_age_breaks Numeric vector; breakpoints for age group aggregation. Default is c(0, 5, ..., Inf).
#' @param transmission_history The assumption about how reported cases relate to true infections over the
#'   historical period: `"circulating_years"` (default), `"reported_cases_only"` (the assumption 0.1.0 made: case
#'   reporting is complete) or `"transmission_only"` (infections from the model alone, with importations). See the
#'   section below.
#' @param circulation_threshold Under `"circulating_years"`, the reported cases per million people per year at or
#'   above which the disease is taken to be circulating. Default 2; 0 keeps transmission on throughout.
#' @param reporting_fraction Share of infections that are reported, used to scale the seeded infections (reported
#'   cases divided by this). A single number, or a vector named by year. Default 1.
#' @param coverage_accuracy Multiplier on the odds of being vaccinated, to represent true coverage differing from
#'   reported coverage. 1 (default) takes reported coverage at face value; 2 halves the unvaccinated share when
#'   coverage is high; 0.5 roughly doubles it.
#' @param vaccine_waning `"default"` (no waning of measles vaccine protection; the vaccine parameter table for other
#'   diseases), `"table"` (the table for every disease, as in 0.1.0) or `"none"`. See [resolve_vaccine_waning()].
#' @param coverage_source `"wuenic"` (default) or `"median"`; see [process_vaccination_routine()].
#' @param seed_floor Minimum number of infections introduced each year under `"circulating_years"`. Default 10.
#' @param dtp_boosters Logical; for diphtheria and pertussis, give the booster doses in the country's WHO schedule
#'   as doses 4 to 6 (default `TRUE`). See [dtp_booster_schedule()]. `FALSE` gives the three-dose primary series only,
#'   as in 0.2.0.
#' @param booster_since First year boosters are given before their coverage data start in 2018: `"history"` (default)
#'   takes each booster's documented start year from [dtp_booster_history] (pertussis boosters in about 25 countries),
#'   and otherwise 1980 in high- and upper-middle-income countries and the first year of reported booster coverage
#'   in low- and lower-middle-income countries; a year applies to every booster. See [booster_start_years()] and
#'   [backfill_booster_coverage()].
#' @param vaccine_duration_scale Multiplier on every waning duration of vaccine protection in the vaccine parameter
#'   table (default 1). See [vaccine_strata_parameters()].
#' @param long_term_protection_odds Multiplier on the odds of long-term vaccine protection (default 1). See
#'   [vaccine_strata_parameters()].
#' @param infection_immunity_years Mean duration of infection-derived immunity in years, `Inf` for lifelong. `NULL`
#'   (default) uses the disease parameter table: lifelong for measles and diphtheria, 10 years for pertussis.
#' @param pertussis_vaccine `"history"` (default): whole-cell or acellular by birth cohort, whole-cell before the
#'   country's switch year in `ap_history` and the type of the current WHO schedule from then on (see
#'   [pertussis_cohort_arrays()]; applied by [run_immunity_history()]); `"schedule"`: the type of the current schedule
#'   for every cohort (see [pertussis_vaccine_type()]); or `"acellular"` or `"whole_cell"` for every cohort.
#' @param ap_history Years of the switch to acellular infant pertussis vaccine. Default [pertussis_ap_history]; a
#'   replacement table with columns `iso3` and `ap_from` can be passed.
#' @param ap_protection_odds Odds multiplier on acellular pertussis vaccine protection (short- and long-term, primary
#'   series and boosters). Default 1.
#' @param measles_waning_years Mean years of long-term measles vaccine protection, after one or two doses (the
#'   table's 500 by default, with waning off unless `vaccine_waning = "table"`). Giving a value turns measles waning
#'   on. Default `NULL`.
#' @param maternal_protection_months Months of maternal protection after birth, in place of the disease table's
#'   "age maternal protection ends" (measles 4, pertussis 2). Default `NULL` (the table).
#' @param measles_mcv1_efficacy Measles only: protection from a first dose given at 9-11 months and at 12 months or
#'   older (short- and long-term), in place of the table's 0.85 and 0.93; one number sets both. Default `NULL`.
#' @param sia_reach Who campaigns reach: `"dynamice"` (default), the rule of the DynaMICE measles model of VIMC
#'   (doses at random among the target population except a never-reached share, `sia_never_reached`), or
#'   `"capped"`, the rule of the previous version (coverage capped at `sia_max_coverage`, zero-dose children reached
#'   at `sia_zero_dose_reach` times the coverage of vaccinated children). See [sia_stratum_coverage()].
#' @param sia_never_reached Share of each cohort reached by campaigns only after everyone else (default 0.077, as
#'   DynaMICE). Used when `sia_reach = "dynamice"`.
#' @param sia_zero_dose_reach Reach of campaigns among children with no dose, relative to vaccinated children
#'   (default 0.65); repeated campaigns reach the same zero-dose children. `NA` gives campaigns the same reach in
#'   every stratum, as up to 0.2.0.9000. Used when `sia_reach = "capped"`.
#' @param sia_max_coverage Cap on campaign coverage (default 0.9, the level of post-campaign coverage surveys). Used
#'   when `sia_reach = "capped"`.
#'
#' @param backfill_odds Odds multiplier on dose-1 coverage in the years before its first report (back-filled by
#'   assumption; see [backfill_pre1980_coverage()]). Default 1. `coverage_accuracy` applies from the first report on,
#'   to dose 1 only; see [adjust_routine_coverage()].
#' @param dtp3_odds Odds multiplier on DTP3 coverage, on top of the dose-1 multiplier, with DTP3 capped at DTP1.
#'   `NULL` (default) is 0.8 for diphtheria and pertussis (DHS surveys find DTP3 over-reported, DTP1 not).
#' @param sia_never_reached_mix Between 0 (default) and 1: the never-reached share of each birth cohort is
#'   `(1 - u) * sia_never_reached + u * (1 - DTP1)`, with DTP1 the country's WUENIC coverage in the birth year
#'   ([never_reached_by_cohort()]).
#' @param mcv2_reach Measles only, between 0 (default) and 1: how far the second routine dose (MCV2) reaches children
#'   who missed the first. Children without MCV1 get MCV2 with probability `mcv2_reach * c2`, and MCV1 recipients with
#'   `(c2 - (1 - c1) * mcv2_reach * c2) / c1`, so that MCV2 coverage stays `c2`; 0 gives MCV2 to MCV1 recipients only
#'   (as up to 0.3.2) and 1 makes the two doses independent. A child with MCV2 but not MCV1 has one dose, given at
#'   the MCV2 age. See [mcv2_reach_split()].
#' @param introduction_years Documented vaccine introduction years used by the pre-1980 back-fill. Default
#'   [vaccination_introduction_years]; pass a replacement table with the same columns to use other years.
#' @param booster_history Documented DTP booster start years, used with `booster_since = "history"`. Default
#'   [dtp_booster_history]; a replacement table with the same columns can be passed.
#' @param annual_ageing Logical; age birth cohorts once a year, everyone moving up one single year of age on 1 January
#'   (see [age_cohorts()]), instead of the model's daily exponential ageing, which spreads a cohort over ages (true age
#'   SD about the square root of age + 1). Needs single years of age (`aggregate_age = FALSE`), and a runner that does
#'   the yearly step ([run_immunity_history()] does). Sets the model's ageing rate to 0, gives each age group from
#'   1 the mean of the death rates of its age and the age below (it holds people half a year younger than its WPP age
#'   through the year), and splits routine doses between the two calendar years of age in which a cohort reaches the
#'   scheduled age. Default `FALSE`.
#' @param custom_migration Optional. Data frame to override default migration data.
#' @param custom_fertility Optional. Data frame to override default fertility data.
#' @param custom_mortality Optional. Data frame to override default mortality data.
#' @param custom_population Optional. Data frame to override default population (total) data.
#' @param custom_contact_matricies Optional. Data frame to override default contact matrix data.
#' @param custom_routine_vaccination Optional. Data frame to override default routine vaccination data.
#' @param custom_sia_vaccination Optional. Data frame to override default SIA vaccination data.
#' @param custom_disease_data Optional. Data frame to override default disease surveillance data.
#' @param custom_vaccination_schedule Optional. Data frame to override default vaccination schedule.
#' @param custom_disease_parameters Optional. Data frame to override default disease parameter values.
#' @param custom_vaccine_parameters Optional. Data frame to override default vaccine parameter values.
#'
#' @return A named list containing structured parameters ready for use in the PREVAIL dynamic transmission model.
#'
#' @details
#' If any \code{custom_*} argument is provided, it replaces the corresponding PREVAIL internal dataset for that run.
#' Demographic custom data is reformatted with \code{\link{reformat_demographic_data}} before use.
#'
#' Demographic data (UN WPP) end before the present day; the last year with data is carried forward to `year_end`.
#' Routine coverage is likewise carried forward from its last year with data.
#'
#' The returned list also carries `history`, which is not used by the model: the reporting assumption, reported
#' cases, seeded infections and transmission status by year, routine coverage and scheduled age by dose and year,
#' the boosters, the protection and waning assigned to each vaccination stratum, and campaign coverage by year and
#' single year of age (`sia`, with `coverage_vaccinated` and `coverage_zero_dose` for the vaccinated and
#' unvaccinated strata).
#'
#' @inheritSection build_transmission_history Reporting assumptions
#'
#' @export


custom_data_process_wrapper <- function(
    iso,
    disease,
    R0,
    cfr_off = TRUE,
    year_start = "",
    year_end = "",
    WHO_seed_switch = TRUE,
    aggregate_age = TRUE,
    new_age_breaks = c(0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, Inf),
    transmission_history = c("circulating_years", "reported_cases_only", "transmission_only"),
    circulation_threshold = 2,
    reporting_fraction = 1,
    coverage_accuracy = 1,
    vaccine_waning = "default",
    coverage_source = c("wuenic", "median"),
    seed_floor = 10,
    dtp_boosters = TRUE,
    booster_since = "history",
    pertussis_vaccine = c("history", "schedule", "acellular", "whole_cell"),
    ap_history = PREVAIL::pertussis_ap_history,
    ap_protection_odds = 1,
    measles_waning_years = NULL,
    maternal_protection_months = NULL,
    measles_mcv1_efficacy = NULL,
    vaccine_duration_scale = 1,
    long_term_protection_odds = 1,
    infection_immunity_years = NULL,
    sia_reach = "dynamice",
    sia_never_reached = 0.077,
    sia_zero_dose_reach = 0.65,
    sia_max_coverage = 0.9,
    annual_ageing = FALSE,
    backfill_odds = 1,
    dtp3_odds = NULL,
    sia_never_reached_mix = 0,
    mcv2_reach = 0,
    introduction_years = PREVAIL::vaccination_introduction_years,
    booster_history = PREVAIL::dtp_booster_history,
    custom_migration = NA,
    custom_fertility = NA,
    custom_mortality = NA,
    custom_population = NA,
    custom_contact_matricies = NA,
    custom_routine_vaccination = NA,
    custom_sia_vaccination = NA,
    custom_disease_data = NA,
    custom_vaccination_schedule = NA,
    custom_disease_parameters = NA,
    custom_vaccine_parameters = NA
) {

  transmission_history <- match.arg(transmission_history)
  coverage_source <- match.arg(coverage_source)
  pertussis_vaccine <- match.arg(pertussis_vaccine)
  if (!isTRUE(WHO_seed_switch)) {
    warning("WHO_seed_switch is deprecated: WHO_seed_switch = FALSE is now transmission_history = \"circulating_years\" with circulation_threshold = 0")
    transmission_history <- "circulating_years"
    circulation_threshold <- 0
  }
  if (length(R0) != 1) stop("R0 must be a single number; its changes over time are set by transmission_history")
  if (length(coverage_accuracy) != 1 || !is.finite(coverage_accuracy) || coverage_accuracy <= 0) {
    stop("coverage_accuracy must be a single positive number")
  }

  if (isTRUE(annual_ageing) && isTRUE(aggregate_age)) stop("annual_ageing needs single years of age (aggregate_age = FALSE)")
  annual_ageing <- isTRUE(annual_ageing)
  if (length(mcv2_reach) != 1 || is.na(mcv2_reach) || mcv2_reach < 0 || mcv2_reach > 1) {
    stop("mcv2_reach must be a single number between 0 and 1")
  }
  if (mcv2_reach > 0 && tolower(disease) != "measles") stop("mcv2_reach is for measles only")

  # ---- Load Package Data ----
  datasets <- list(
    migration              = PREVAIL::UN_WPP_migration,
    fertility              = PREVAIL::UN_WPP_fertility,
    mortality              = PREVAIL::UN_WPP_mortality,
    population_all         = PREVAIL::UN_WPP_population_total,
    population_female      = PREVAIL::UN_WPP_population_female,
    contact_matricies      = PREVAIL::contact_matricies,
    routine_vaccination    = PREVAIL::WHO_vaccination_routine,
    sia_vaccination        = PREVAIL::VIMC_vaccination_sia,
    disease_data           = PREVAIL::WHO_disease_reports,
    vaccination_schedule   = PREVAIL::WHO_vaccination_schedule,
    pre1980                = PREVAIL::vaccination_pre1980,
    disease_parameters     = PREVAIL::disease_parameters %>% dplyr::filter(tolower(disease) == !!disease),
    vaccine_parameters     = PREVAIL::vaccine_parameters %>% dplyr::filter(disease == !!disease)
  )

  #Get years
  years_all <- get_years(1950:lubridate::year(base::Sys.Date()), start = year_start, end = year_end)

  # ---- Override with Custom Inputs if Provided ----
  if (all(!is.na(custom_migration)))            datasets$migration            <- reformat_demographic_data(custom_data = custom_migration, age_required = NA, iso = iso, years = years_all, fill_method = "closest", value_allocation = "maintain")
  if (all(!is.na(custom_fertility)))            datasets$fertility            <- reformat_demographic_data(custom_data = custom_fertility, age_required = 15:49, iso = iso, years = years_all, fill_method = "closest", value_allocation = "maintain")
  if (all(!is.na(custom_mortality)))            datasets$mortality            <- reformat_demographic_data(custom_data = custom_mortality, age_required = 0:100, iso = iso, years = years_all, fill_method = "closest", value_allocation = "maintain")
  if (all(!is.na(custom_population)))           datasets$population_all       <- reformat_demographic_data(custom_data = custom_population, age_required = 0:100, iso = iso, years = years_all, fill_method = "closest", value_allocation = "split")
  if (all(!is.na(custom_contact_matricies)))    datasets$contact_matricies    <- reformat_contact_matrix(custom_data = custom_contact_matricies, iso = iso, age_required = 0:100, fill_method = "closest", value_allocation = "maintain")
  if (all(!is.na(custom_routine_vaccination)))  datasets$routine_vaccination  <- reformat_vaccination(custom_data = custom_routine_vaccination, iso = iso, disease = disease)
  if (all(!is.na(custom_sia_vaccination)))      datasets$sia_vaccination      <- reformat_vaccination(custom_data = custom_sia_vaccination, iso = iso, disease = disease)
  if (all(!is.na(custom_disease_data)))         datasets$disease_data         <- reformat_cases(custom_data = custom_disease_data, iso = iso, disease = disease)
  if (all(!is.na(custom_vaccination_schedule))) datasets$vaccination_schedule <- reformat_vaccination_schedule(custom_vaccination_schedule, iso = iso, disease = disease)
  if (all(!is.na(custom_disease_parameters)))   datasets$disease_parameters   <- reformat_parameters(default_parameters = datasets$disease_parameters, custom_parameters = custom_disease_parameters, disease = disease, type = "disease")
  if (all(!is.na(custom_vaccine_parameters)))   datasets$vaccine_parameters   <- reformat_parameters(default_parameters = datasets$vaccine_parameters, custom_parameters = custom_vaccine_parameters, disease = disease, type = "vaccine")

  # ---- DTP boosters and pertussis vaccine type ----
  is_dtp <- tolower(disease) %in% c("diphtheria", "pertussis")
  boosters <- if (is_dtp && isTRUE(dtp_boosters)) {
    dtp_booster_schedule(datasets$vaccination_schedule, iso, disease, datasets$routine_vaccination)
  } else {
    NULL
  }
  pertussis_tables <- NULL
  ap_switch_year <- NA_real_
  if (tolower(disease) == "pertussis") {
    by_cohort <- pertussis_vaccine == "history"
    if (pertussis_vaccine %in% c("schedule", "history")) {
      pertussis_vaccine <- pertussis_vaccine_type(datasets$vaccination_schedule, iso)
    }
    if (by_cohort) {
      ap_switch_year <- ap_history$ap_from[ap_history$iso3 == iso][1]
      pertussis_tables <- list(acellular = select_pertussis_vaccine(datasets$vaccine_parameters, "acellular"),
                               whole_cell = select_pertussis_vaccine(datasets$vaccine_parameters, "whole_cell"))
    }
    datasets$vaccine_parameters <- select_pertussis_vaccine(datasets$vaccine_parameters, pertussis_vaccine)
  } else {
    pertussis_vaccine <- NA_character_
  }
  if (tolower(disease) == "measles" && !is.null(measles_waning_years)) {
    if (length(measles_waning_years) != 1 || !is.finite(measles_waning_years) || measles_waning_years <= 0) {
      stop("measles_waning_years must be a single positive number")
    }
    vp <- as.data.frame(datasets$vaccine_parameters)
    vp$value[vp$parameter == "long_term_waning"] <- measles_waning_years
    datasets$vaccine_parameters <- vp
    vaccine_waning <- "table"
  }
  if (!is.null(maternal_protection_months)) {
    if (length(maternal_protection_months) != 1 || !is.finite(maternal_protection_months) || maternal_protection_months <= 0) {
      stop("maternal_protection_months must be a single positive number")
    }
    dp <- as.data.frame(datasets$disease_parameters)
    row <- dp$parameter == "age maternal protection ends"
    dp$mean[row] <- maternal_protection_months
    dp$unit[row] <- "months"
    datasets$disease_parameters <- dp
  }
  if (!is.null(measles_mcv1_efficacy)) {
    if (tolower(disease) != "measles") stop("measles_mcv1_efficacy is for measles only")
    if (!length(measles_mcv1_efficacy) %in% 1:2 || any(!is.finite(measles_mcv1_efficacy)) ||
        any(measles_mcv1_efficacy < 0 | measles_mcv1_efficacy > 1)) {
      stop("measles_mcv1_efficacy must be one or two numbers between 0 and 1")
    }
    eff <- rep_len(measles_mcv1_efficacy, 2)
    vp <- as.data.frame(datasets$vaccine_parameters)
    prot <- vp$parameter %in% c("short_term_protection", "long_term_protection")
    vp$value[prot & vp$vaccine == "MCV1 9-11 months"] <- eff[1]
    vp$value[prot & vp$vaccine == "MCV1 12+ months"] <- eff[2]
    datasets$vaccine_parameters <- vp
  }

  # ---- Prepare Inputs ----
  preprocessed <- prepare_model_inputs(
    iso = iso,
    disease = disease,
    vaccine = disease,
    n_age = 101,
    migration = datasets$migration,
    fertility = datasets$fertility,
    mortality = datasets$mortality,
    population_all = datasets$population_all,
    population_female = datasets$population_female,
    contact_matricies = datasets$contact_matricies,
    disease_data = datasets$disease_data,
    vaccination_data_routine = datasets$routine_vaccination,
    vaccination_data_sia = datasets$sia_vaccination,
    year_start = year_start, year_end = year_end,
    coverage_source = coverage_source,
    boosters = boosters,
    proxy_iso = if (all(is.na(custom_routine_vaccination))) country_proxy(iso) else NA_character_
  )

  # ---- Generate Parameters from Case and Vaccine Data ----
  cv_params <- case_vaccine_to_param(
    demog_data = preprocessed$processed_demographic_data,
    processed_vaccination = preprocessed$processed_vaccination_data,
    processed_vaccination_sia = preprocessed$processed_vaccination_sia,
    processed_case = preprocessed$processed_case_data,
    vaccination_schedule = datasets$vaccination_schedule %>% dplyr::filter(iso3 == iso),
    vaccination_pre1980 = datasets$pre1980,
    vaccine_parameters = datasets$vaccine_parameters,
    disease_parameters = datasets$disease_parameters,
    custom_routine_vaccination = custom_routine_vaccination,
    custom_sia_vaccination = custom_sia_vaccination,
    disease = disease,
    R0 = R0,
    processed_case_reports = preprocessed$processed_case_reports,
    transmission_history = transmission_history,
    circulation_threshold = circulation_threshold,
    reporting_fraction = reporting_fraction,
    seed_floor = seed_floor,
    coverage_accuracy = coverage_accuracy,
    vaccine_waning = vaccine_waning,
    boosters = boosters,
    booster_since = booster_start_years(boosters, iso, disease, booster_since, history = booster_history,
                                        routine_vaccination = datasets$routine_vaccination),
    vaccine_duration_scale = vaccine_duration_scale,
    long_term_protection_odds = long_term_protection_odds,
    infection_immunity_years = infection_immunity_years,
    sia_reach = sia_reach,
    sia_never_reached = sia_never_reached,
    sia_zero_dose_reach = sia_zero_dose_reach,
    sia_max_coverage = sia_max_coverage,
    backfill_odds = backfill_odds,
    dtp3_odds = dtp3_odds,
    sia_never_reached_mix = sia_never_reached_mix,
    mcv2_reach = mcv2_reach,
    introduction_years = introduction_years,
    routine_vaccination = datasets$routine_vaccination,
    pertussis_tables = pertussis_tables,
    pertussis_current = if (identical(pertussis_vaccine, "whole_cell")) "wp" else "ap",
    ap_switch_year = ap_switch_year,
    ap_protection_odds = ap_protection_odds
  )

  disease_value <- function(name) {
    datasets$disease_parameters %>% subset(parameter == name) %>% dplyr::pull(mean) %>% as.numeric()
  }
  recovery_rate <- 1 / disease_value("infectious period")
  # The model applies the case fatality parameters as a daily probability of death while infectious. Convert the
  # case fatality ratios so that the share of cases who die equals the ratio (in 0.1.0 the ratio itself was used
  # as the daily probability).
  cfr_normal_daily <- cfr_to_daily_probability(disease_value("cfr for standard cases"), recovery_rate)
  cfr_severe_daily <- cfr_to_daily_probability(disease_value("cfr for severe cases"), recovery_rate)

  cv_params$annual_ageing <- annual_ageing
  cv_params$mcv2_reach <- mcv2_reach

  # ---- Time Scaling and Change Points ----
  times <- list(
    mig  = base::sort(base::floor(preprocessed$processed_demographic_data$tt_migration * 365)),
    vac  = base::sort(base::floor(cv_params$tt_vaccination * 365)),
    seed = base::sort(base::floor(cv_params$tt_seeded))
  )

  # ---- Optional Aggregation to New Age Structure ----
  aggregated_inputs <- aggregate_inputs(
    preprocessed = preprocessed,
    cv_params = cv_params,
    new_age_breaks = new_age_breaks,
    aggregate_age = aggregate_age
  )

  inputs <- aggregated_inputs$inputs
  default_inputs <- aggregated_inputs$default_inputs

  #Update aging and calculation of reproduction parameters
  aging_reproduction <- calc_aging_and_repro(
    aggregate_age = aggregate_age,
    new_age_breaks = new_age_breaks,
    inputs = inputs,
    default_inputs = default_inputs,
    disease_param = datasets$disease_parameters
  )

  # ---- Return Packaged Parameters ----
  packed_params <- param_packager(

    #Population parameters
    n_age                        = length(unique(inputs$age_beta_mod$dim1)),
    n_vacc                       = preprocessed$processed_demographic_data$input_data$n_vacc,
    n_risk                       = preprocessed$processed_demographic_data$input_data$n_risk,
    population                   = inputs$population,
    female_population            = inputs$female_population,
    repro_weight = aging_reproduction$repro_weight,
    contact_matrix               = inputs$contact_matrix,
    S0                           = inputs$N0,
    Rpop0                        = 0,
    I0                           = 0,
    repro_low                    = aging_reproduction$repro_low,
    repro_high                   = aging_reproduction$repro_high,
    age_maternal_protection_ends = aging_reproduction$maternal_prot_end,

    #Demographic changes
    crude_birth                  = inputs$crude_birth,
    crude_death                  = inputs$crude_death,
    aging_rate                   = if (annual_ageing) 0 else aging_reproduction$aging_rate,
    migration_in_number          = inputs$mig_in,
    migration_distribution_values = inputs$mig_dist,
    migration_represent_current_pop = 1,

    #Vaccination parameters
    vaccination_coverage         = inputs$vacc_cov,
    short_term_waning            = data.frame(dim1 = seq_along(cv_params$vaccine_strata$short_term_waning), value = cv_params$vaccine_strata$short_term_waning),
    long_term_waning             = data.frame(dim1 = seq_along(cv_params$vaccine_strata$long_term_waning), value = cv_params$vaccine_strata$long_term_waning),
    age_vaccination_beta_modifier = inputs$age_beta_mod,
    protection_weight_vacc       = disease_value("maternal protection (vaccine)") * aging_reproduction$maternal_prot_weight,
    protection_weight_rec        = disease_value("maternal protection (infection)") * aging_reproduction$maternal_prot_weight,

    #Disease parameters
    incubation_rate              = 1 / disease_value("incubation period"),
    recovery_rate                = recovery_rate,
    severe_recovery_rate         = recovery_rate,
    prop_severe                  = disease_value("proportion severe (hospitalized)"),
    prop_complications           = disease_value("proportion severe with complications"),
    natural_immunity_waning      = if (cv_params$nat_waning == 0) 0 else 1 / cv_params$nat_waning,
    R0                           = cv_params$R0,
    cfr_normal                   = if (isTRUE(cfr_off)) 0 else cfr_normal_daily,
    cfr_severe                   = if (isTRUE(cfr_off)) 0 else cfr_severe_daily,
    cfr_normal_real              = cfr_normal_daily,
    cfr_severe_real              = cfr_severe_daily,

    #Time parameters
    tt_R0                        = cv_params$tt_R0,
    tt_birth_changes             = times$mig,
    tt_death_changes             = times$mig,
    tt_migration                 = times$mig,
    tt_vaccination_coverage      = times$vac,
    tt_seeded                    = times$seed,

    #Cases
    seeded                       = inputs$seeded
  )

  # With annual ageing an age group holds, through the year, people half a year younger than the WPP age it is named
  # by (age a in completed years on 1 January, a + 1 on 31 December), so it takes the mean of the death rates of ages
  # a - 1 and a (age 0, filled by births through the year, keeps its own)
  if (annual_ageing) {
    cd <- packed_params$crude_death
    packed_params$crude_death[-1, , ] <- (cd[-1, , , drop = FALSE] + cd[-dim(cd)[1], , , drop = FALSE]) / 2
  }

  # Attach input metadata
  packed_params$input_data <- data.frame(
    iso              = iso,
    disease          = disease,
    R0               = R0,
    year_start       = preprocessed$processed_demographic_data$input_data$year_start,
    year_end         = preprocessed$processed_demographic_data$input_data$year_end,
    WHO_seed_switch  = WHO_seed_switch,
    aggregate_age    = aggregate_age,
    age_breaks       = if (aggregate_age) {
      paste(new_age_breaks, collapse = ";")
    } else {
      paste(seq(1, 101), collapse = ";")
    },
    transmission_history = cv_params$transmission_history,
    circulation_threshold = circulation_threshold,
    coverage_accuracy = coverage_accuracy,
    backfill_odds = backfill_odds,
    dtp3_odds = if (is_dtp) (if (is.null(dtp3_odds)) 0.8 else dtp3_odds) else NA_real_,
    vaccine_waning   = resolve_vaccine_waning(vaccine_waning, disease),
    coverage_source  = coverage_source,
    pertussis_vaccine = pertussis_vaccine,
    pertussis_by_cohort = !is.null(pertussis_tables),
    ap_protection_odds = ap_protection_odds,
    measles_waning_years = if (is.null(measles_waning_years)) NA_real_ else measles_waning_years,
    maternal_protection_months = if (is.null(maternal_protection_months)) NA_real_ else maternal_protection_months,
    mcv1_efficacy_9_11m = if (is.null(measles_mcv1_efficacy)) NA_real_ else measles_mcv1_efficacy[1],
    mcv1_efficacy_12m = if (is.null(measles_mcv1_efficacy)) NA_real_ else rep_len(measles_mcv1_efficacy, 2)[2],
    vaccine_duration_scale = vaccine_duration_scale,
    long_term_protection_odds = long_term_protection_odds,
    sia_reach = sia_reach,
    sia_never_reached = sia_never_reached,
    sia_zero_dose_reach = sia_zero_dose_reach,
    sia_max_coverage = sia_max_coverage,
    sia_never_reached_mix = sia_never_reached_mix,
    mcv2_reach = mcv2_reach,
    infection_immunity_years = if (cv_params$nat_waning == 0) Inf else cv_params$nat_waning / 365,
    demography_last_year = preprocessed$processed_demographic_data$input_data$demography_last_year,
    annual_ageing = annual_ageing
  )

  # Not used by the model: what went into the historical inputs, for diagnostics
  packed_params$history <- list(
    transmission = cv_params$transmission_summary,
    routine_coverage = cv_params$routine_coverage,
    routine_coverage_true = cv_params$routine_coverage_true,
    first_report_year = cv_params$first_report_year,
    dose_ages = cv_params$dose_ages,
    boosters = boosters,
    vaccine_strata = cv_params$vaccine_strata$table,
    sia = cv_params$sia,
    contact_population = preprocessed$processed_demographic_data$contact_population,
    pertussis_cohort = if (is.null(cv_params$pertussis_cohort)) NULL else
      c(cv_params$pertussis_cohort, list(ages = if (aggregate_age) utils::head(new_age_breaks, -1) else 0:100))
  )

  packed_params

}

#' Convert a Case Fatality Ratio to a Daily Probability of Death
#'
#' The model draws deaths among the infectious each day with probability `cfr` on top of background mortality, and
#' recoveries each day with probability `recovery_rate`. For the share of cases who die to equal a case fatality
#' ratio `cfr`, the daily probability has to be `recovery_rate * cfr / (1 - cfr)`.
#'
#' @param cfr Case fatality ratio (proportion of cases who die).
#' @param recovery_rate Daily probability of recovery.
#'
#' @return Daily probability of death while infectious.
#' @keywords internal
cfr_to_daily_probability <- function(cfr, recovery_rate) {
  cfr <- pmin(pmax(cfr, 0), 0.999)
  recovery_rate * cfr / (1 - cfr)
}
