# PREVAIL
<img src="img/PREVAIL_logo_upd.png" alt="PREVAIL logo" align="right" width=20% height=200% />

**PR**ojection of **E**pidemics and **VA**ccination **I**mpact under **L**apses in coverage

<!-- badges: start -->
[![R-CMD-check](https://github.com/jameel-institute/PREVAIL/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/jameel-institute/PREVAIL/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

PREVAIL is an R package for transmission modelling of vaccine-preventable diseases (measles, diphtheria and
pertussis) in settings where routine immunisation is disrupted or in decline. It is built on
[odin2](https://mrc-ide.github.io/odin2/) and [dust2](https://mrc-ide.github.io/dust2/): a stochastic,
age-, vaccination- and risk-structured model, with country inputs (WUENIC vaccination coverage, campaigns, reported
cases, UN World Population Prospects demography and contact matrices) packaged in the package. Its development is
supported by Community Jameel and builds on earlier work funded by the FCDO on mortality modelling in Gaza.

At version 0.6 the package does two things.

- **Immunity histories.** `run_immunity_history()` runs the model through a country's own vaccination and case
  history and returns who is susceptible and who is protected, by age, today. `run_immunity_ensemble()` and
  `run_immunity_draws()` do this for a grid of parameter values or for posterior draws from a fit, and
  `write_jicvp_inputs()` and `write_jicvp_form_asset()` write the result as the inputs of the JICVP web tool.
- **Scenario projections.** `data_load_process_wrapper()` and `run_model()` set up and run the model forward from a
  starting state under a vaccination scenario, and `scenario_compare()` and `summary_plots()` compare scenarios.
  `fit_transmission_model()` fits the model to serosurveys.

## Installation

```r
# install.packages("remotes")
remotes::install_github("jameel-institute/PREVAIL")
```

The development version of `dust2` is installed from GitHub (`mrc-ide/dust2`, listed in `Remotes`), and installing
the package compiles the model, so a C++ toolchain is needed.

## Example

Measles in Palestine, with a basic reproduction number of 15, run through the country's history to 2000 (leave
`year_end` out to run to the latest year with data):

```r
library(PREVAIL)

h <- run_immunity_history("PSE", "measles", R0 = 15, year_end = 2000)

# the effective reproduction number at the end of the history
h$summary$reff

# immunity by age group: susceptible, protected by vaccine, protected by past infection
head(h$by_age[, c("age", "susceptible", "immune_vaccine", "immune_infection")])
```

## Learn more

- `vignette("immunity_history")`: run a history, read it, run an ensemble from draws and write the JICVP inputs.
- `vignette("Getting_started")`: a basic end-to-end simulation. The other articles cover `vignette("demography")`,
  `vignette("vaccination")`, `vignette("disease")` and `vignette("fitting")`.
- Reference and articles: <https://jameel-institute.github.io/PREVAIL/>
- `NEWS.md` lists what changed in each version.
