#' Last Slice of a Parameter Along its Final (Time) Dimension
#'
#' Several model parameters (births, deaths, migration, the population) are stored by year as the last dimension of
#' an array. This returns the final year, flattened, with the first dimension varying fastest.
#'
#' @param a An array or matrix whose last dimension is time.
#' @return A numeric vector.
#' @keywords internal
last_time_slice <- function(a) {

  # an array that has no time dimension is already the final value
  d <- dim(a)
  if (is.null(d)) return(as.numeric(a))

  # fold every dimension but the last into rows, then keep the last column
  k <- length(d)
  as.numeric(matrix(a, nrow = prod(d[-k]), ncol = d[k])[, d[k]])
}

#' Fill in a Contact Matrix Shared by Every World
#'
#' Every world of an ensemble carries the same contact matrix, twice (in `inputs` and in `form`), and at single
#' years of age that is by far the largest thing in a saved run. An ensemble that was kept on disk may therefore
#' hold it on the first world alone. This puts it back on the others, so that a saved ensemble can be written out
#' again exactly as a freshly run one would be.
#'
#' @param x A `prevail_immunity_ensemble`.
#' @return The ensemble, with every world carrying a contact matrix.
#' @keywords internal
fill_shared_contacts <- function(x) {
  from_inputs <- x$worlds[[1]]$inputs$contact_matrix
  from_form <- x$worlds[[1]]$form$contact_matrix
  for (i in seq_along(x$worlds)) {
    if (is.null(x$worlds[[i]]$inputs$contact_matrix)) x$worlds[[i]]$inputs$contact_matrix <- from_inputs
    if (!is.null(x$worlds[[i]]$form) && is.null(x$worlds[[i]]$form$contact_matrix)) {
      x$worlds[[i]]$form$contact_matrix <- from_form
    }
  }
  x
}

#' Model Parameters a Projection Needs besides the State
#'
#' Collects, from a parameter list made by [custom_data_process_wrapper()], the scenario-independent parameters the
#' model needs to carry a state forward: natural history, contact matrix, vaccine protection and waning, ageing and
#' demography. Anything that changes by year is taken at its final value, because a projection from the end of the
#' history carries the final year forward. Arrays over age group and vaccination stratum are flattened with the age
#' group varying fastest.
#'
#' Waning is written as one rate per stratum, taken from the youngest age group. Where a pertussis history has
#' cohorts primed with whole-cell vaccine and a current schedule of acellular vaccine, a projection therefore wanes
#' the older cohorts at the acellular rate. Their protection by age is kept.
#'
#' @param params Parameter list from [custom_data_process_wrapper()].
#' @return A named list in the order of the JICVP web tool's form assets, see [write_jicvp_form_asset()].
#' @keywords internal
jicvp_form_params <- function(params) {

  # a flat numeric vector, kept as an array in JSON even when it has length one
  flat <- function(a) as.numeric(as.vector(a))

  # waning is stored by age group and stratum, and the tool takes one rate per stratum: that of the youngest age
  # group, which is the vaccine in the current schedule. The rates differ by age only in a pertussis history with a
  # documented switch from whole-cell to acellular vaccine, where the cohorts primed with whole-cell vaccine wane
  # more slowly than the rate written here
  by_stratum <- function(a) {
    if (is.null(dim(a))) flat(a) else flat(matrix(a, nrow = params$n_age)[1, ])
  }

  list(
    n_age = params$n_age,
    n_vacc = params$n_vacc,
    n_risk = params$n_risk,

    # natural history
    incubation_rate = params$incubation_rate,
    recovery_rate = params$recovery_rate,
    natural_immunity_waning = params$natural_immunity_waning,
    prop_severe = flat(params$prop_severe),
    severe_recovery_rate = params$severe_recovery_rate,
    cfr_normal = flat(params$cfr_normal),
    cfr_severe = flat(params$cfr_severe),
    prop_complications = flat(params$prop_complications),

    # who mixes with whom, and how well vaccine protects
    contact_matrix = flat(params$contact_matrix),
    age_vaccination_beta_modifier = flat(params$age_vaccination_beta_modifier),

    # demography in the final year, constant from here on (hence a single time point at day 0)
    crude_death = last_time_slice(params$crude_death),
    no_death_changes = 1,
    tt_death_changes = 0,
    crude_birth = last_time_slice(params$crude_birth),
    no_birth_changes = 1,
    tt_birth_changes = 0,
    repro_low = params$repro_low,
    repro_high = params$repro_high,
    repro_weight = last_time_slice(params$repro_weight),
    simp_birth_death = params$simp_birth_death,
    aging_rate = flat(params$aging_rate),
    age_maternal_protection_ends = params$age_maternal_protection_ends,
    protection_weight_vacc = params$protection_weight_vacc,
    protection_weight_rec = params$protection_weight_rec,
    no_migration_changes = 1,
    tt_migration = 0,
    migration_in_number = last_time_slice(params$migration_in_number),
    migration_distribution_values = last_time_slice(params$migration_distribution_values),

    # waning out of each vaccination stratum
    short_term_waning = by_stratum(params$short_term_waning),
    long_term_waning = by_stratum(params$long_term_waning)
  )
}

#' Which Wider Age Band Each Age Group Falls In
#'
#' Works out, from a history's own age breaks, which of a set of wider age bands each of its age groups belongs to.
#' The bands have to be built out of whole age groups, so that no age group is split between two of them.
#'
#' @param age_breaks The history's `age_breaks`: lower bounds separated by semicolons and ending in `Inf` for a run
#'   in age bands, or one entry per age group for a run at single years of age, where the groups are ages 0 to 100.
#' @param n_src How many age groups the history has, which says which of the two `age_breaks` is.
#' @param lower Lower bounds of the target bands, for example `c(0:4, seq(5, 80, by = 5))` for single years of age
#'   under five and five-year bands above.
#'
#' @return A list with `group` (the band each age group falls in), `n_band`, `n_src`, `breaks` (the new age break
#'   string), `width` and `src_width` (the width in years of each band and of each age group, the open-ended last
#'   one running to 101 as the model's do; see [model_aging_rate()]) and `indicator`, a band-by-age-group matrix of
#'   ones and zeros that does the summing.
#' @keywords internal
jicvp_age_bands <- function(age_breaks, n_src, lower) {

  # where each of the history's age groups starts. A run in age bands lists their lower bounds and a closing Inf; a
  # run at single years of age lists one entry per group, which are ages 0 to 100
  src <- as.numeric(strsplit(age_breaks, ";", fixed = TRUE)[[1]])
  src_lower <- if (length(src) == n_src + 1) src[-length(src)] else seq_len(n_src) - 1
  if (length(src_lower) != n_src) stop("age_breaks does not describe ", n_src, " age groups")

  # a band that began part way through an age group would have to split it, which the counts cannot do
  lower <- sort(unique(as.numeric(lower)))
  if (lower[1] != src_lower[1]) {
    stop("the first age band must start at the first age group (age ", src_lower[1], ")")
  }
  if (!all(lower %in% src_lower)) stop("every age band must begin where one of the history's age groups begins")

  # each age group joins the last band that starts at or below it
  group <- findInterval(src_lower, lower)
  n_band <- length(lower)

  # a band-by-age-group matrix of ones and zeros: multiplying by it adds the age groups of each band together
  indicator <- matrix(0, n_band, n_src)
  indicator[cbind(group, seq_len(n_src))] <- 1

  list(group = group, n_band = n_band, n_src = n_src,
       breaks = paste(c(lower, "Inf"), collapse = ";"),
       width = diff(c(lower, 101)), src_width = diff(c(src_lower, 101)),
       indicator = indicator)
}

#' Collapse a History or Ensemble onto Wider Age Bands
#'
#' Rewrites every world of an ensemble at a coarser age resolution, so that a state fitted at single years of age can
#' be written out on the age bands the JICVP web tool expects without running the model again at the coarser
#' resolution (which would change the dynamics, and so the immunity the tool shows). Only what
#' [write_jicvp_inputs()] and [write_jicvp_form_asset()] read is collapsed: the dimensions and age breaks, the state
#' and its compartments, the routine vaccination inputs and the model parameters in `form`. The diagnostics a world
#' carries for its own sake (`summary`, `by_age`, `coverage`, the infection series) are left at the resolution they
#' were produced at.
#'
#' Each quantity is collapsed by what it means in the model:
#' \describe{
#'   \item{Counts}{The compartments, the state, migration numbers and the age distribution are numbers of people
#'   (or shares of them), so they add up within a band.}
#'   \item{Contacts}{`contact_matrix[i, j]` is the contacts a day one person of age `i` makes with people of age `j`
#'   (the model's `lambda_contact`). Contacts with a band are all of its ages' contacts together, so the columns
#'   add up; the contacts of a band are those of an average person in it, so the rows take a population-weighted
#'   mean. The result is scaled back to a dominant eigenvalue of one, the convention that makes the model's
#'   \eqn{\beta = R_0 / D} reproduce `R0` (see [normalise_contact_matrix()]).}
#'   \item{Rates and shares}{Vaccine protection, case fatality, severity, complications, deaths and births are per
#'   person, so they take a mean weighted by the people they apply to: by age group and stratum where they differ by
#'   stratum, by the reproductive population for births, and by the age group's population otherwise.}
#'   \item{Vaccination rates}{A daily probability of vaccination competes with ageing out of the age group, so what
#'   it is worth is the share vaccinated while passing through it. Those shares combine over the age groups of a
#'   band and the total goes back to a daily rate at the band's own, slower ageing (see
#'   [coverage_to_daily_rate()]), which keeps the coverage each dose achieves.}
#'   \item{Ageing}{People leave a band after its width in years, not after one year, so the ageing rate is the
#'   reciprocal of the band width (see [model_aging_rate()]).}
#'   \item{Age indices}{The reproductive age bounds, the age at which maternal protection ends and the age group
#'   each dose is given in point at an age group, so they move to the band that contains it.}
#'   \item{Maternal protection}{A band is wider than an age group, so the model then protects the whole of the band
#'   the last protected age group falls in, and that band holds more susceptible people than the age groups that
#'   were protected. The two maternal protection weights are therefore multiplied by the share of the band's
#'   effective susceptibles who were in a protected age group. The band then loses the same susceptibility as the
#'   age groups did, and the effective reproduction number of the collapsed state is that of the run. The share is
#'   that of the collapsed state: it is not updated as a projection changes who in the band is susceptible.}
#' }
#'
#' @param x A `prevail_immunity_ensemble` (see [as_immunity_ensemble()]).
#' @param lower Lower bounds of the target age bands.
#' @return The ensemble, with every world collapsed onto the bands.
#' @keywords internal
collapse_jicvp_ages <- function(x, lower) {
  x$worlds <- lapply(x$worlds, collapse_jicvp_world, lower = lower)
  x
}

#' Collapse One World onto Wider Age Bands
#'
#' @param w A `prevail_immunity_history`.
#' @param lower Lower bounds of the target age bands.
#' @return The world, collapsed; see [collapse_jicvp_ages()].
#' @keywords internal
collapse_jicvp_world <- function(w, lower) {

  if (w$dims$n_risk != 1) stop("collapsing age groups is only set up for a single risk group")
  bands <- jicvp_age_bands(w$age_breaks, w$dims$n_age, lower)
  A <- bands$indicator
  n_src <- bands$n_src
  n_band <- bands$n_band

  # counts add up within a band: fold everything past the age group into columns, add the age groups of each band
  # together, then put the original shape back with the bands in place of the age groups
  band_sum <- function(a) {
    d <- if (is.null(dim(a))) length(a) else dim(a)
    out <- A %*% matrix(as.numeric(a), nrow = n_src)
    if (length(d) == 1) as.numeric(out) else array(out, dim = c(n_band, d[-1]))
  }

  # rates and shares are per person, so a band's value is the mean over the people it applies to. `weights` holds
  # those people, either one number per age group or one per age group and column; a band with nobody in it falls
  # back on a plain mean of its age groups
  band_mean <- function(a, weights) {
    d <- if (is.null(dim(a))) length(a) else dim(a)
    m <- matrix(as.numeric(a), nrow = n_src)
    wt <- matrix(as.numeric(weights), nrow = n_src, ncol = ncol(m))
    total <- A %*% wt
    out <- ifelse(total > 0, (A %*% (m * wt)) / total, (A %*% m) / as.numeric(A %*% rep(1, n_src)))
    if (length(d) == 1) as.numeric(out) else array(out, dim = c(n_band, d[-1]))
  }

  # the people each rate or share applies to, from the unrounded compartments: by age group and stratum, and by age
  # group
  comp <- w$state$compartments
  pop_age_vacc <- Reduce(`+`, lapply(comp, collapse_risk))
  pop_age <- rowSums(pop_age_vacc)

  # contacts: add up the columns of each band, then take a population-weighted mean down the rows, and scale the
  # result back to a dominant eigenvalue of one so that R0 still means R0 in the collapsed model
  band_contacts <- function(C) {
    normalise_contact_matrix(band_mean(matrix(as.numeric(C), n_src, n_src) %*% t(A), pop_age))
  }

  # people leave a band after its width in years, so the daily chance of ageing out is the reciprocal of that width
  # (the same as model_aging_rate() gives for a run at these bands). The vaccination rates below are set against it
  aging <- 1 / (365 * bands$width)

  # a daily vaccination probability is worth the share it vaccinates before they age out of the age group. Combine
  # those shares over a band (vaccinated anywhere in it) and turn the total back into a daily rate at the band's own
  # ageing rate, so the dose reaches the same share of the cohort
  band_rates <- function(rates) {
    m <- matrix(as.numeric(rates), nrow = n_src)
    missed <- (1 - m)^(365 * bands$src_width)
    reached <- 1 - exp(A %*% log(pmax(missed, .Machine$double.xmin)))
    out <- coverage_to_daily_rate(reached, aging)
    array(out, dim = c(n_band, ncol(m)))
  }

  # ---- dimensions ----
  w$dims$n_age <- n_band
  w$age_breaks <- bands$breaks

  # ---- the state and the compartments it was rounded from ----
  for (nm in c("S0", "I0", "Rpop0")) w$state[[nm]] <- band_sum(w$state[[nm]])
  w$state$compartments <- lapply(comp, band_sum)

  # effective susceptibles by age group before anything is averaged: susceptible people, with vaccine protection
  # counted twice, as the model's effective reproduction number counts it. Used for maternal protection below
  eff_src <- rowSums(collapse_risk(comp$S) * (1 - w$inputs$protection)^2)

  # ---- the routine vaccination and contact inputs ----
  w$inputs$contact_matrix <- band_contacts(w$inputs$contact_matrix)
  w$inputs$protection <- band_mean(w$inputs$protection, pop_age_vacc)
  w$inputs$age_distribution <- band_sum(w$inputs$age_distribution)
  w$inputs$dose_age_group <- bands$group[w$inputs$dose_age_group]
  w$inputs$vaccination_rates <- band_rates(w$inputs$vaccination_rates)

  # ---- the model parameters a projection needs ----
  # a history written before these were kept has none, and only the inputs file needs them anyway
  if (is.null(w$form)) return(w)
  f <- w$form
  f$n_age <- n_band

  # per-person shares that differ by stratum as well as by age, so the weight is the people of that age in that
  # stratum rather than the whole band
  for (nm in c("prop_severe", "cfr_normal", "cfr_severe", "prop_complications", "age_vaccination_beta_modifier")) {
    f[[nm]] <- as.numeric(band_mean(matrix(f[[nm]], nrow = n_src), pop_age_vacc))
  }
  f$contact_matrix <- as.numeric(band_contacts(f$contact_matrix))

  # migration is a number of people by age group and stratum
  f$migration_in_number <- as.numeric(band_sum(matrix(f$migration_in_number, nrow = n_src)))

  # the model draws births from the reproductive population, `repro_weight` times the people of reproductive age, so
  # the birth rate is averaged over that and `repro_weight` over the whole age group: together they keep both the
  # reproductive population and the births it produces
  in_range <- seq_len(n_src) >= f$repro_low & seq_len(n_src) <= f$repro_high
  repro_pop <- pop_age * f$repro_weight * in_range
  f$crude_birth <- as.numeric(band_mean(f$crude_birth, repro_pop))
  f$repro_weight <- as.numeric(band_mean(f$repro_weight, pop_age))

  # deaths are a per-person rate over the whole age group
  f$crude_death <- as.numeric(band_mean(f$crude_death, pop_age))

  # age indices move to the band that holds them
  f$repro_low <- bands$group[f$repro_low]
  f$repro_high <- bands$group[f$repro_high]

  # maternal protection covered the age groups up to this one, and now covers every band up to the one it is in
  protected_src <- seq_len(n_src) <= f$age_maternal_protection_ends
  f$age_maternal_protection_ends <- bands$group[f$age_maternal_protection_ends]
  protected_band <- seq_len(n_band) <= f$age_maternal_protection_ends

  # those bands hold more susceptible people than the protected age groups did, so both weights are scaled by the
  # share of the bands' effective susceptibles who were in a protected age group. The bands' own number is taken
  # from the collapsed state and protection, which is what the collapsed model works with
  eff_band <- rowSums(collapse_risk(w$state$compartments$S) * (1 - w$inputs$protection)^2)
  share <- if (sum(eff_band[protected_band]) > 0) {
    min(sum(eff_src[protected_src]) / sum(eff_band[protected_band]), 1)
  } else 1
  f$protection_weight_vacc <- f$protection_weight_vacc * share
  f$protection_weight_rec <- f$protection_weight_rec * share

  # people now spend the width of the band in it rather than a single year
  f$aging_rate <- aging

  w$form <- f
  w
}

#' Put a History or an Ensemble in the Form the Exporters Expect
#'
#' @param x A `prevail_immunity_history` or `prevail_immunity_ensemble`.
#' @return A `prevail_immunity_ensemble` (a single history becomes an ensemble of one world with weight 1).
#' @keywords internal
as_immunity_ensemble <- function(x) {

  # a single history is an ensemble of one world
  if (inherits(x, "prevail_immunity_history")) {
    if (is.null(x$weight)) x$weight <- 1
    x <- structure(list(iso = x$iso, disease = x$disease, worlds = list(x)), class = "prevail_immunity_ensemble")
  }
  if (!inherits(x, "prevail_immunity_ensemble")) {
    stop("x must come from run_immunity_history(), run_immunity_ensemble() or run_immunity_draws()")
  }
  x
}

#' Write Present-Day Immunity as a JICVP Inputs File
#'
#' Writes the result of [run_immunity_history()], [run_immunity_ensemble()] or [run_immunity_draws()] as the
#' `version: 2` inputs file read by the JICVP web tool (`site/inputs/<ISO>_<disease>.json`): the starting immunity of
#' each plausible world and the routine vaccination to carry forward. It is the same information as
#' [write_immunity_json()], in the layout the tool reads. Pair it with [write_jicvp_form_asset()], which writes the
#' model parameters.
#'
#' @section Layout:
#' State vectors are flat, with `k = age + n_age * stratum` (age group fastest, 0-based), of length
#' `n_age * n_vacc * n_risk` with `n_risk = 1`. Stratum 0 is unvaccinated; dose `d` has a long-term stratum `2d - 1`
#' and a short-term stratum `2d` (in the `vaccine` block they are numbered from 1). `S0` is the susceptible
#' compartment (including the vaccinated who are protected), `Rpop0` the recovered and `I0` the exposed and infectious
#' together, each in whole people (integers). Their sum differs from `population` by a few people because each is
#' rounded on its own.
#'
#' \describe{
#'   \item{`iso`, `disease`, `version`, `year_start`}{Country and disease, the format version (2) and the year the
#'   state refers to (its first day): where a projection starts.}
#'   \item{`dims`, `age_breaks`}{`n_age`, `n_vacc`, `n_risk` (always 1); lower bounds of the age groups separated by
#'   semicolons.}
#'   \item{`routine`}{`vaccine`: the first dose, for display; `year`: the year of the latest reported coverage;
#'   `coverage`: that coverage by dose; `age_groups`: the age group (from 0) each dose is given in; `dose1_age`:
#'   that of the first dose; `later`: daily probabilities of vaccination for doses 2 and later, flat over age group
#'   and stratum. They do not depend on the coverage accuracy in PREVAIL, which acts on the first dose only; the tool
#'   multiplies them by each world's `accuracy` all the same. It is non-zero only at the age group of dose `d` in the two strata of
#'   dose `d - 1`, the people who can move on to dose `d`. The first dose is zero here, because the tool works dose 1
#'   out from `coverage` itself.}
#'   \item{`circulating`}{`now`, `last_year`, `threshold_per_million`: whether the disease is taken to be circulating
#'   in the final year, the last year it was, and the reported-case threshold used to decide.}
#'   \item{`vaccine`}{For each dose: `dose`, and for `short` and `long`: `stratum` (from 1), `protection` and `years`
#'   (mean time before waning, `null` if protection does not wane). Shown on the methods page and checked against the
#'   form asset. These are the first world's, and so are a label for the ensemble rather than a value every world
#'   shares: where protection or waning was fitted it differs from draw to draw, and each world's own values are in
#'   its `params`.}
#'   \item{`seed_age_weights`}{Share of the population in each age group, used to place introduced infections by
#'   age.}
#'   \item{`worlds`}{One entry per world, in the order of the ensemble: `R0`, `accuracy` (coverage accuracy, which the
#'   tool applies to the routine rates), `seed`, `w` (weight; sums to one), `reff`, `susc`, `vacc`, `population`,
#'   `infected`, `S0`, `Rpop0`, `I0` and `params`. `reff` is the model's effective reproduction number of this state (see
#'   [effective_reproduction_number()]): the dominant eigenvalue of the next-generation matrix `R0 * e_i * C[i, j]`
#'   with `e_i = (1 - q_i) sum_v S[i, v] (1 - m_v)^2 / N_i`, where `m_v` is vaccine protection and `q_i` the maternal
#'   protection of the youngest age groups, `susc` the share of the population that is effectively susceptible, `vacc` the share in a
#'   vaccinated stratum, and `infected` the number currently exposed or infectious.
#'
#'   `params` holds the model parameters this world was run with that differ from the form asset's, and is `null`
#'   when none do. A fitted parameter differs from draw to draw, but the form asset can hold only one value per
#'   model parameter, so these have to travel with the world: `age_vaccination_beta_modifier` (vaccine protection
#'   by age group and stratum, flat with the age group varying fastest), `short_term_waning` and `long_term_waning`
#'   (by stratum), `natural_immunity_waning`, `protection_weight_vacc`, `protection_weight_rec` and
#'   `age_maternal_protection_ends`. Which ones appear depends on the disease: measles fits the first-dose take and
#'   the months of maternal protection, the DTP diseases fit how fast vaccine and natural immunity wane. A projection
#'   must lay a world's `params` over the form asset before running it, or every draw is run with the first draw's
#'   vaccine and maternal parameters and the ensemble carries no parameter uncertainty.}
#' }
#'
#' The tool picks a world by its weight and, when a scenario fixes `R0` or the coverage accuracy, only among worlds
#' with exactly that value. An ensemble of posterior draws, whose values are continuous, cannot be filtered that way.
#'
#' @param x A `prevail_immunity_history` or `prevail_immunity_ensemble` object. All worlds must have the same
#'   dimensions and `n_risk = 1`.
#' @param file Path of the JSON file to write. If `NULL` the JSON is returned as a string instead.
#' @param digits Significant digits for non-integer numbers. Default 6.
#' @param age_bands Lower bounds of wider age bands to write the state on, for a history run at single years of age:
#'   `c(0:4, seq(5, 80, by = 5))` gives single years of age under five and five-year bands above. The state is
#'   collapsed onto them (see [collapse_jicvp_ages()]), rather than the model being run again at the coarser
#'   resolution, which would change the dynamics. Default `NULL`, write the age groups the history has. Pass the
#'   same bands to [write_jicvp_form_asset()], so that the two files agree.
#'
#'   Keep the ages under five as single years. In an age band the model gives a routine dose at a steady rate over
#'   the whole band (see [coverage_to_daily_rate()]), so in a band of ages 0 to 4 an infant dose reaches children of
#'   every age under five. A single-year history gave that dose at its scheduled age, and holds more unvaccinated
#'   infants and fewer unvaccinated older children than a five-year band would settle at. A projection from such a
#'   state on `seq(0, 80, by = 5)` therefore starts at the right effective reproduction number and then drifts while
#'   routine vaccination works through the band: in one fitted run of measles in the United Kingdom from 1.07 to 0.99
#'   in six months, against 1.07 to 1.06 with single years under five.
#'
#' @return The JSON string if `file` is `NULL`, otherwise the list that was written (invisibly).
#' @seealso [write_jicvp_form_asset()], [write_immunity_json()]
#' @examples
#' \dontrun{
#' ens <- run_immunity_ensemble("GBR", "measles", R0 = c(12, 15, 18),
#'                              coverage_accuracy = c(0.7, 1, 1.4), year_end = 2025)
#' write_jicvp_inputs(ens, "GBR_measles.json")
#' write_jicvp_form_asset(ens, "gbr__measles.json")
#'
#' # a history fitted at single years of age, written on single years under five and five-year bands above
#' h <- run_immunity_history("GBR", "measles", R0 = 15, year_end = 2025, aggregate_age = FALSE)
#' bands <- c(0:4, seq(5, 80, by = 5))
#' write_jicvp_inputs(h, "GBR_measles.json", age_bands = bands)
#' write_jicvp_form_asset(h, "gbr__measles.json", age_bands = bands)
#' }
#' @export
write_jicvp_inputs <- function(x, file = NULL, digits = 6, age_bands = NULL) {

  x <- as_immunity_ensemble(x)

  # an ensemble read back from disk may carry the contact matrix on the first world only, since it is the same in
  # every one and is the largest thing a saved run holds
  x <- fill_shared_contacts(x)

  # a state fitted at single years of age is collapsed onto the wider bands before anything is written
  if (!is.null(age_bands)) x <- collapse_jicvp_ages(x, age_bands)

  first <- x$worlds[[1]]
  n_age <- first$dims$n_age
  n_vacc <- first$dims$n_vacc
  if (first$dims$n_risk != 1) stop("the JICVP tool has no risk groups: n_risk must be 1")

  # every world has to share the layout, or the flat vectors would mean different things
  same_dims <- vapply(x$worlds, function(w) identical(unlist(w$dims), unlist(first$dims)), logical(1))
  if (!all(same_dims)) stop("all worlds must have the same dimensions")

  # whole people, kept as an array in JSON even if there is only one element
  count <- function(a) I(as.integer(round(as.vector(a))))

  # weights sum to one, in the order of the ensemble (which fixes the order the tool samples worlds in)
  weights <- vapply(x$worlds, function(w) w$weight, numeric(1))
  weights <- weights / sum(weights)

  # ---- routine vaccination ----
  # the final year's daily vaccination probabilities (age group by stratum), from the world whose coverage accuracy is
  # nearest 1. The coverage accuracy only moves the odds of the first dose in PREVAIL: the rates for later doses follow
  # the coverage of the dose before them and are the same in every world, so they need no rescaling here
  accuracy <- vapply(x$worlds, function(w) w$assumptions$coverage_accuracy, numeric(1))
  reference <- x$worlds[[which.min(abs(log(accuracy)))]]
  rates <- matrix(reference$inputs$vaccination_rates, nrow = n_age, ncol = n_vacc)

  # age group (counted from 0) in which each dose is given
  dose_age <- first$inputs$dose_age_group - 1
  n_dose <- length(dose_age)

  # `later` holds the rates for doses 2 and on only: dose d is given in age group dose_age[d] to those in the two
  # strata of dose d - 1, which are strata 2d - 3 and 2d - 2 counted from 0 (columns 2d - 2 and 2d - 1 of `rates`).
  # Everything else, including the first dose, is left at zero: the tool works the first dose out from the coverage,
  # and campaigns are not carried forward
  later <- matrix(0, nrow = n_age, ncol = n_vacc)
  for (d in seq_len(n_dose)[-1]) {
    cols <- c(2 * d - 2, 2 * d - 1)
    cols <- cols[cols <= n_vacc]
    later[dose_age[d] + 1, cols] <- rates[dose_age[d] + 1, cols]
  }

  # ---- vaccines ----
  # protection and mean time to waning by dose, with strata counted from 1 as in the form asset
  strata <- first$inputs$vaccine_strata
  null_if_na <- function(v) if (is.na(v) || is.infinite(v)) NULL else v
  vaccine <- lapply(seq_len(nrow(strata)), function(i) {
    list(
      dose = strata$dose[i],
      short = list(stratum = strata$short_stratum[i], protection = strata$short_term_protection[i],
                   years = null_if_na(strata$short_term_waning_years[i])),
      long = list(stratum = strata$long_stratum[i], protection = strata$long_term_protection[i],
                  years = null_if_na(strata$long_term_waning_years[i]))
    )
  })

  # the label of the first dose, which is all the tool shows of it
  first_dose <- if (tolower(x$disease) == "measles") "MCV1" else "DTPCV1"

  # ---- the parameters that differ between draws ----
  # The form asset holds one value per model parameter and the tool's own schema rejects anything nested there, so
  # a parameter that was fitted, and therefore differs from draw to draw, has to travel with its world instead.
  # These are the ones that can: vaccine protection and waning (measles fits the first-dose take, the DTP diseases
  # fit how fast protection wanes), how fast natural immunity wanes, and the maternal protection a newborn starts
  # with. Everything else in the form asset (natural history, contact matrix, demography, ageing) is the same in
  # every world and stays there.
  per_world_params <- c("age_vaccination_beta_modifier", "short_term_waning", "long_term_waning",
                        "natural_immunity_waning", "protection_weight_vacc", "protection_weight_rec",
                        "age_maternal_protection_ends")

  # a single number in JSON, as in the form asset; everything else is an array even with one element
  param_scalars <- c("natural_immunity_waning", "protection_weight_vacc", "protection_weight_rec",
                     "age_maternal_protection_ends")

  # the form asset is written from the first world, so that world is the reference: a world whose value matches it
  # writes nothing at all, which is why a disease whose protection is not fitted costs no extra file size
  reference_form <- first$form
  world_params <- function(w) {
    if (is.null(w$form) || is.null(reference_form)) return(NULL)
    d <- list()
    for (k in per_world_params) {
      v <- w$form[[k]]
      if (is.null(v) || isTRUE(all.equal(v, reference_form[[k]], tolerance = 1e-12))) next
      d[[k]] <- if (k %in% param_scalars) as.numeric(v) else I(as.numeric(v))
    }
    if (!length(d)) NULL else d
  }

  # ---- worlds ----
  worlds <- lapply(seq_along(x$worlds), function(i) {
    w <- x$worlds[[i]]
    comp <- w$state$compartments

    # susceptible people by age group and stratum, and everyone by age group, from the unrounded compartments
    S <- collapse_risk(comp$S)
    N <- rowSums(S + collapse_risk(comp$E) + collapse_risk(comp$I) + collapse_risk(comp$Is) +
                   collapse_risk(comp$R) + collapse_risk(comp$Rc))

    # maternal protection of the youngest age groups, as the model applies it to this state; a history kept
    # without its model parameters has none to apply
    maternal <- if (is.null(w$form)) 0 else maternal_protection(comp, w$form)

    # the model's effective reproduction number of this state
    reff <- effective_reproduction_number(S, N, w$inputs$protection, w$inputs$contact_matrix, w$R0, maternal)

    list(
      R0 = w$R0,
      accuracy = w$assumptions$coverage_accuracy,
      seed = w$seed,
      w = weights[i],
      reff = reff,
      susc = w$summary$susceptible,
      vacc = w$summary$vaccinated,
      population = round(w$summary$population),
      infected = round(w$summary$infected),
      S0 = count(w$state$S0),
      Rpop0 = count(w$state$Rpop0),
      I0 = count(w$state$I0),

      # the fitted parameters of this draw, absent when they match the form asset's
      params = world_params(w)
    )
  })

  out <- list(
    iso = x$iso,
    disease = x$disease,
    version = 2,
    year_start = first$year_end,
    dims = first$dims,
    age_breaks = first$age_breaks,
    routine = list(
      vaccine = first_dose,
      year = first$inputs$routine_coverage_year,
      coverage = I(first$inputs$routine_coverage),
      age_groups = I(dose_age),
      dose1_age = dose_age[1],
      later = I(as.numeric(as.vector(later)))
    ),
    circulating = list(
      now = first$inputs$circulating_now,
      last_year = null_if_na(first$inputs$last_circulating_year),
      threshold_per_million = first$assumptions$circulation_threshold
    ),
    vaccine = vaccine,
    seed_age_weights = I(first$inputs$age_distribution),
    worlds = worlds
  )

  json <- jsonlite::toJSON(out, auto_unbox = TRUE, digits = I(digits), null = "null", na = "null", pretty = FALSE)
  if (is.null(file)) return(json)
  writeLines(json, file)
  invisible(out)
}

#' Write the Model Parameters as a JICVP Form Asset
#'
#' Writes the scenario-independent model parameters of a history or ensemble as the JSON file the JICVP web tool
#' keeps beside each inputs file (`stores/prevail/formAssets/<iso lowercase>__<disease>.json`): natural history, the
#' contact matrix, vaccine protection and waning, ageing, births, deaths and migration. They are the parameters
#' [run_immunity_history()] ended the run with, so the projection continues the model that built the state, with each
#' year-by-year input held at its final value. The vaccine protection and waning here must agree with the `vaccine`
#' block of [write_jicvp_inputs()].
#'
#' Arrays over age group and stratum are flat with the age group varying fastest. The case fatality arrays are those
#' the history was run with, which are zero (deaths from disease are not part of the history).
#'
#' @param x A `prevail_immunity_history` or `prevail_immunity_ensemble` object. The first world's parameters are
#'   written. Most of them are the same in every world, but a fitted one is not: measles fits the first-dose take
#'   and the months of maternal protection, and the DTP diseases fit how fast vaccine and natural immunity wane.
#'   This file can hold only one value per model parameter, so the draws' own values are written per world by
#'   [write_jicvp_inputs()], in each world's `params`, and a projection has to lay those over these.
#' @param file Path of the JSON file to write. If `NULL` the JSON is returned as a string instead.
#' @param age_bands Lower bounds of wider age bands to write the parameters on, for a history run at single years of
#'   age; see [write_jicvp_inputs()], and [collapse_jicvp_ages()] for how each parameter is collapsed. Default
#'   `NULL`, write the age groups the history has.
#'
#' @return The JSON string if `file` is `NULL`, otherwise the list that was written (invisibly).
#' @seealso [write_jicvp_inputs()]
#' @export
write_jicvp_form_asset <- function(x, file = NULL, age_bands = NULL) {

  x <- as_immunity_ensemble(x)

  # the parameters are kept with every history; a run that kept its full parameter list can be unpacked directly
  if (is.null(x$worlds[[1]]$form) && !is.null(x$worlds[[1]]$params)) {
    x$worlds[[1]]$form <- jicvp_form_params(x$worlds[[1]]$params)
  }
  if (is.null(x$worlds[[1]]$form)) {
    stop("this history carries no model parameters: re-run it with the current run_immunity_history()")
  }
  x <- fill_shared_contacts(x)

  # the parameters go onto the wider bands with the same rules the state does, so the two files agree
  if (!is.null(age_bands)) x <- collapse_jicvp_ages(x, age_bands)

  first <- x$worlds[[1]]
  form <- first$form

  # the scalar parameters stay single numbers; every other element is an array in JSON, even with one element
  scalars <- c("n_age", "n_vacc", "n_risk", "incubation_rate", "recovery_rate", "natural_immunity_waning",
               "severe_recovery_rate", "no_death_changes", "no_birth_changes", "repro_low", "repro_high",
               "simp_birth_death", "age_maternal_protection_ends", "protection_weight_vacc", "protection_weight_rec",
               "no_migration_changes")
  for (n in setdiff(names(form), scalars)) form[[n]] <- I(form[[n]])

  json <- jsonlite::toJSON(form, auto_unbox = TRUE, digits = NA, null = "null", na = "null", pretty = FALSE)
  if (is.null(file)) return(json)
  writeLines(json, file)
  invisible(form)
}
