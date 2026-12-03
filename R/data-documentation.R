#' Social Contact Matrices (Prem et al. 2021)
#'
#' Contacts a day of a person in each five-year age band (0-4, ..., 70-74, 75+) with people in each band, all
#' locations, by country (a list named by ISO3 code). Countries take the matrix of Prem et al. (2021, 177 countries),
#' else that of Prem et al. (2017), else the mean of the Prem 2021 matrices in their WHO region and income group; see
#' [contact_matrix_sources]. Built by `data-raw/contact_matrices.R`. Expanded to single years of age by
#' [contact_matrix_single_year()].
#'
#' @format A list of 16x16 numeric matrices named by ISO3 code.
#' @source Prem K, van Zandvoort K, Klepac P, et al. (2021). PLoS Comput Biol 17(7): e1009098.
#'   https://doi.org/10.1371/journal.pcbi.1009098; github.com/kieshaprem/synthetic-contact-matrices. Prem K, Cook AR,
#'   Jit M (2017). PLoS Comput Biol 13(9): e1005697. https://doi.org/10.1371/journal.pcbi.1005697
"contact_matricies"

#' Source of Each Country's Contact Matrix
#'
#' Which matrix each country in [contact_matricies] takes: `"Prem 2021"`, `"Prem 2017"`, or the mean of the Prem 2021
#' matrices of its WHO region and income group (for example Australia, Japan and Niue: WPR high income; Haiti: AMR
#' lower-middle income).
#'
#' @format A data frame with columns `iso3` and `source`.
"contact_matrix_sources"

#' WHO Global Reported Cases of Vaccine-Preventable Diseases (1980–2025)
#'
#' Annual country-level case reports for vaccine-preventable diseases collected by WHO via the Joint Reporting Form
#' (2025 values provisional). Built by `data-raw/WHO_disease_reports.R` from the portal export of 2 December 2026.
#'
#' @format A data frame with columns:
#' - iso3: 3-digit ISO country code
#' - name: Country or territory name
#' - year: Year of report
#' - disease_short: Short disease name
#' - disease_description: Full description of disease
#' - cases: Number of reported cases
#' @source WHO Immunization Dashboard: https://immunizationdata.who.int/
"WHO_disease_reports"

#' UN World Population Prospects 2024: Fertility Rates
#'
#' Estimated Total Fertility Rate (live births per 1,000 women) by age (15–49) and country, from the 2024 UN WPP.
#'
#' @format A data frame with columns:
#' - area: Country or territory
#' - iso3: 3-digit ISO code
#' - year: Year
#' - x15 to x49: Live births per 1,000 women, by age
#' @source UN DESA Population Division, World Population Prospects 2024: estimates to 2023, medium-variant
#'   projections for 2024-2030 (added by `data-raw/WPP_projections.R`)
"UN_WPP_fertility"

#' UN World Population Prospects 2024: Crude Death Rates
#'
#' Crude Death Rates (deaths per 1,000 population) by single year age bands 0–100, from the 2024 UN WPP.
#'
#' @format A data frame with columns:
#' - area: Country or territory
#' - iso3: 3-digit ISO code
#' - year: Year
#' - x0 to x100: Crude death rates
#' @source UN DESA Population Division, World Population Prospects 2024: estimates to 2023, medium-variant
#'   projections for 2024-2030 (added by `data-raw/WPP_projections.R`)
"UN_WPP_mortality"

#' UN World Population Prospects 2024: Net Migration Rate
#'
#' Net migration rate per 1,000 population, with no age disaggregation, from the 2024 UN WPP.
#'
#' @format A data frame with columns:
#' - area: Country or territory
#' - iso3: 3-digit ISO code
#' - year: Year
#' - migration_rate_1000: Net migration rate
#' @source UN DESA Population Division, World Population Prospects 2024: estimates to 2023, medium-variant
#'   projections for 2024-2030 (added by `data-raw/WPP_projections.R`)
"UN_WPP_migration"

#' UN World Population Prospects 2024: Total Population
#'
#' Total population (in thousands) by single year of age (0–100), as of 1 July, from the 2024 UN WPP.
#'
#' @format A data frame with columns:
#' - area: Country or territory
#' - iso3: 3-digit ISO code
#' - year: Year
#' - x0 to x100: Total population counts
#' @source UN DESA Population Division, World Population Prospects 2024: estimates to 2023, medium-variant
#'   projections for 2024-2030 (added by `data-raw/WPP_projections.R`)
"UN_WPP_population_total"

#' UN World Population Prospects 2024: Female Population
#'
#' Female population (in thousands) by single year of age (0–100), as of 1 July, from the 2024 UN WPP.
#'
#' @format A data frame with columns:
#' - area: Country or territory
#' - iso3: 3-digit ISO code
#' - year: Year
#' - x0 to x100: Female population counts
#' @source UN DESA Population Division, World Population Prospects 2024: estimates to 2023, medium-variant
#'   projections for 2024-2030 (added by `data-raw/WPP_projections.R`)
"UN_WPP_population_female"

#' Supplementary Immunization Activities (SIA) Coverage Estimates
#'
#' Campaign coverage by single year of age. Measles, diphtheria and pertussis campaigns are built from the WHO WIISE
#' campaign file: cancelled and postponed activities and routine activities are dropped (for diphtheria and pertussis
#' also infant-only doses and under-five vaccination weeks), doses are those reported, else coverage times target,
#' else coverage times the population in the target ages, and are spread over the target ages by population. The
#' target ages are parsed from the age group text, with documented defaults where it cannot be read (listed in
#' `data-raw/sia_campaign_age_defaults.csv`). For diphtheria and pertussis, doses are shared over the rounds recorded
#' for one campaign, which gives persons reached. A WIISE measles campaign is dropped where VIMC has measles
#' campaigns in that country-year, in which case VIMC's are used. Rubella, MenA and polio campaigns come from the
#' campaign data used in Shattock et al. (2024), VIMC's measles, rubella and MenA campaigns from the same
#' repository, and campaigns missing from WIISE from the literature (`data-raw/sia_campaigns_literature.csv`;
#' coverage is the share of each age in the band, and a literature row replaces other sources at the same country,
#' year and age, as for Great Britain's 1994 school campaign, ages 5-16 at 92\%).
#' Coverage is doses given over the population at that age, since the model gives each campaign as one dose to
#' everyone reached. It is not fully vaccinated persons (doses divided by the routine schedule), the unit of the
#' EPI50 pipeline, with the campaigns of 2020-25 from the WHO immunization data portal (to 2025; 2024-25 coverage over
#' the WPP 2024 medium-variant population). Built by
#' `data-raw/sia_campaigns.R`.
#'
#' @format A data frame with columns:
#' - area: Country
#' - year: Year
#' - age: Age
#' - coverage: Doses over the population at that age, capped at 0.996
#' - disease: Disease
#' - vaccine: Vaccine
#' - source: "wiise" (WHO campaign data), "vimc" (VIMC campaign coverage) or "literature"
#' @source WHO WIISE campaign data; Shattock et al., 2024, The Lancet. https://doi.org/10.1016/S0140-6736(24)00850-X;
#'   VIMC coverage from https://github.com/arranhamlet/epi50-vaccine-impact
"VIMC_vaccination_sia"

#' WHO Routine Infant Immunization Coverage (WUENIC)
#'
#' Routine immunization coverage estimates (WUENIC) by country, vaccine, dose, and year, with the administrative and
#' official figures that countries report. WUENIC covers 1980-2025 (the July 2026 revision); the other figures also
#' run to 2025. Built by `data-raw/WHO_vaccination_routine.R`.
#'
#' @format A data frame with columns:
#' - iso3: 3-digit ISO code
#' - area: Country or territory
#' - vaccine: Vaccine name
#' - vaccine_description: Description of vaccine
#' - coverage_category: Type of coverage
#' - coverage_description: Coverage description
#' - coverage: Coverage percent
#' - dose_order: Order of dose
#' - disease: Disease
#' @source WHO Immunization Dashboard: https://immunizationdata.who.int/global; WHO/UNICEF Estimates of National
#'   Immunization Coverage, 2025 revision (released 15 July 2026), coverage-data.xlsx export
#'   https://srhdpeuwpubsa-geecgzbpd5h0fueu.z01.azurefd.net/whdh/WIISE/export/coverage-data.xlsx
"WHO_vaccination_routine"

#' WHO Reported Vaccination Schedules
#'
#' Current vaccination schedules for children, adolescents, and adults as reported to the WHO.
#'
#' @format A data frame with columns:
#' - iso3: 3-digit ISO code
#' - area: Country or territory
#' - WHO_region: WHO region
#' - year: Year
#' - vaccine_code: Vaccine identifier code
#' - vaccine_description: Vaccine description
#' - schedulerounds: Schedule rounds
#' - target_pop: Target population
#' - target_pop_description: Description of target group
#' - geoarea: Geographic area
#' - age_administered: Age at administration
#' - comment: Comments
#' @source WHO Immunization Dashboard: https://immunizationdata.who.int/global
"WHO_vaccination_schedule"

#' Historical Vaccination Introduction and Coverage (Pre-1980)
#'
#' Estimated vaccine introduction year, starting coverage, and 1970 coverage for diseases, income groups, and WHO regions.
#'
#' @format A data frame with columns:
#' - disease: Disease name
#' - income_group: World Bank income group
#' - who_region: WHO region
#' - introduction_year: Year of introduction
#' - starting_coverage_percent: Starting coverage (%)
#' @source Historical estimates compiled from various national sources
"vaccination_pre1980"

#' Pre-1980 Routine Coverage Assumptions From the Method Document
#'
#' Introduction year, starting coverage and 1970 coverage by disease, income group and WHO region, transcribed from
#' the pre-1980 tables of the historical coverage method document and used to back-fill routine coverage before 1980 in
#' [run_immunity_history()]. Built by `data-raw/pre1980_backfill.R`.
#'
#' @format A data frame of 72 rows with columns:
#' \describe{
#'   \item{disease}{`"measles"`, `"diphtheria"` or `"pertussis"`.}
#'   \item{income_group}{World Bank income group, as in [vaccination_pre1980].}
#'   \item{who_region}{WHO region (`AFRO`, `AMRO`, `EMRO`, `EURO`, `SEARO`, `WPRO`).}
#'   \item{introduction_year}{First number in the document's introduction year (`"1970s"` is 1970).}
#'   \item{starting_coverage_percent}{Coverage in the introduction year, percent.}
#'   \item{coverage_1970_percent}{Coverage in 1970, percent ("<10\\%" is taken as 5).}
#'   \item{introduction_text,starting_coverage_text,coverage_1970_text}{The document's text, kept verbatim.}
#' }
#' @source OJ's method document, tab pre_1980.
"vaccination_pre1980_doc"

#' Documented Country Vaccine Introduction Years
#'
#' Years in which routine (or mass) vaccination started with the first dose (`dose` 1), or the second measles dose
#' (`dose` 2), for countries where the evidence is of high or medium confidence. First-dose years replace the
#' introduction year of [vaccination_pre1980_doc]; second-dose years start the MCV2 back-fill (see
#' [backfill_pre1980_coverage()]).
#' Built by `data-raw/pre1980_backfill.R` from the measles, diphtheria and pertussis history files, with national
#' diphtheria and pertussis starts found since in `data-raw/dtp_introduction_years.csv` (diphtheria: France 1938,
#' Australia 1940, New Zealand 1941, Japan 1948, Denmark 1950, Norway 1952; pertussis: Australia 1942, New Zealand
#' 1960, Denmark 1961), and overridden where `data-raw/introduction_years_2026.csv` (a literature search for countries
#' whose first WUENIC report is after 1980) has a high- or medium-confidence year: for example measles in Denmark from
#' 1987 (MMR), Luxembourg 1986, Belgium 1985, Switzerland 1976 and Austria 1974.
#'
#' @format A data frame with columns `iso3`, `disease`, `dose`, `introduction_year`, `confidence` (`"high"` or
#'   `"medium"`),
#'   `source`, `note` and `fell_before_first_report` (pertussis coverage fell after a 1970s vaccine scare, so the
#'   1970 coverage of the doc is kept above the first reported value: Great Britain, Ireland, Sweden, West Germany).
#' @source Sources are given by row in the `source` column.
"vaccination_introduction_years"

#' Parent, Predecessor or Neighbour of Countries Without Their Own Data
#'
#' Territories, successor states and countries the World Bank does not classify, each with the country used in its
#' place. A country takes its proxy's WHO region or income group where it has none (see [country_region_income()]),
#' and its proxy's routine coverage of a dose in the years before its own first report of that dose (see
#' [borrow_proxy_coverage()]): Montenegro and Kosovo from Serbia, South Sudan from Sudan, Timor-Leste from Indonesia,
#' territories from their parent state, and Andorra, Liechtenstein, the Holy See and Western Sahara from a neighbour.
#' Built by `data-raw/pre1980_backfill.R` from `data-raw/country_proxies.csv`.
#'
#' @format A data frame with columns `iso3`, `proxy_iso3`, `relation` (state in free association, successor state,
#'   territory or neighbour) and `note`.
#' @source Political status as listed in the UN M49 standard and the WHO country list.
"vaccination_country_proxies"

#' Documented Limits on a Proxy Country's Coverage
#'
#' Upper limits on the coverage a country borrows from its proxy ([vaccination_country_proxies]) before its own first
#' report, where its own coverage is documented to have been lower (see [borrow_proxy_coverage()]). South Sudan takes
#' Sudan's national coverage before 2007, but the 2006 Southern Sudan Household Health Survey found 43.6\% DTP1,
#' 24.0\% DTP3 and 43.3\% measles vaccination among children aged 12-23 months (card or mother's report; 10.3\% DTP3
#' by card), against 55\% DTP3 for Sudan as a whole and 80-90\% in Sudan's WUENIC series. South Sudan's first WUENIC
#' values (2007: DTP1 35\%, DTP3 25\%, MCV1 36\%) agree with the survey. The borrowed series is capped at the survey
#' values, so it follows Sudan's lower coverage of the 1980s and holds the survey level from when Sudan's rises above
#' it. Built by `data-raw/pre1980_backfill.R` from `data-raw/proxy_coverage_caps.csv`.
#'
#' @format A data frame with columns `iso3`, `disease`, `dose_order`, `coverage_percent`, `source` and `note`.
#' @source Government of Southern Sudan Ministry of Health and Southern Sudan Centre for Census, Statistics and
#'   Evaluation. Southern Sudan Household Health Survey 2006 report, Table CH.1; Mbabazi et al. Pan Afr Med J
#'   2013;16:110.
"vaccination_proxy_caps"

#' Documented Coverage Overrides From 1980
#'
#' Antigen-specific coverage that replaces the WUENIC DTP series where it does not measure the antigen modelled: United
#' Kingdom and Ireland diphtheria (WUENIC DTP3 follows pertussis uptake; diphtheria-containing coverage was higher),
#' and Swedish pertussis (no pertussis vaccine in 1979-1995). For measles: the second dose before its first WUENIC
#' report in Finland (to 2015), Sweden, Norway, Denmark and Great Britain (`data-raw/measles_overrides_2026.csv`),
#' indexed by the year the cohort reaches PREVAIL's MCV2 age rather than the year it was given (a dose given at 12 in
#' Sweden in 1993 went to the cohort born 1981, which reaches PREVAIL's age 7 in 1988); and German MCV1 in 1980-90,
#' where WUENIC appears to cover West Germany only (0.2 x 0.95 + 0.8 x WUENIC, low confidence). Used when
#' routine coverage is prepared in [run_immunity_history()]. Built by `data-raw/pre1980_backfill.R`.
#'
#' @format A data frame with columns `iso3`, `disease`, `dose_order`, `year` and
#'   `coverage_percent` (anchor years, interpolated linearly between), `override_to` (last year the override can
#'   apply; WUENIC is used earlier where it reaches an override that raises coverage) and `source`.
#' @source Sources are given by row in the `source` column.
"vaccination_overrides"

#' Start Years of DTP Booster Doses
#'
#' Documented years from which a country gave a pertussis-containing booster dose at a given age, used to set when
#' each modelled booster starts (see [booster_start_years()]). A booster in the latest WHO schedule matches a row when
#' its age is within `age_min` to `age_max`; for boosters without a row see [booster_start_years()]. Built by
#' `data-raw/dtp_booster_history.R` from the pertussis vaccination history notes and, for diphtheria, the ESEN/ESEN2
#' schedules, national sources and WHO introduction flags (`data-raw/diph_boosters_2026.csv`).
#'
#' @format A data frame with columns `disease`, `iso3`, `age_min`, `age_max` (years), `from_year`, `source`, `note`
#'   and `year_type` (`"introduction"`, the start year, or `"at_or_before"`, a year by which the booster was given).
#' @source Sources are given by row in the `source` column.
"dtp_booster_history"

#' Year of the Switch to Acellular Pertussis Vaccine
#'
#' The first year acellular pertussis vaccine was used for the infant series, by country, used to split recent
#' pertussis doses and vaccinated birth cohorts into whole-cell and acellular (see [recent_doses()] and
#' [pertussis_cohort_arrays()]). Countries without a row keep the vaccine type of their latest WHO schedule in every
#' year. Built by `data-raw/pertussis_ap_history.R` from the pertussis vaccination history notes and the 2026
#' literature search (`data-raw/introduction_years_2026.csv`), which adds Croatia from 2008 (when acellular vaccine
#' replaced whole-cell for the whole infant series), and Greece from 1997 (Makis et al. 2017; one review gives
#' 1995).
#'
#' @format A data frame with columns `iso3`, `ap_from`, `confidence` and `source`.
#' @source Sources are given by row in the `source` column.
"pertussis_ap_history"

#' Vaccine Efficacy and Duration Parameters
#'
#' Dose-specific efficacy and duration estimates for measles, diphtheria, and pertussis.
#'
#' For diphtheria and pertussis, `dose` is the number of doses received when the estimate applies (see
#' [vaccine_strata_parameters()]). Pertussis has a three-dose primary series row (3) and a booster row (5).
#' Diphtheria has rows for three doses (the primary series), four doses (one booster) and five or more, built by
#' `data-raw/immunity_parameters.R`: the short-term stratum is antitoxin at or above 0.1 IU/mL, lasting on average
#' 2.5, 10.3 and 25.1 years divided by log(2) (the time for the geometric mean to fall below 0.1 IU/mL, Kitamura et al.
#' 2022, so that half have left by then); the long-term stratum is basic protection, which does not wane back to
#' unvaccinated, with long-term protection 0.5, 0.7 and 0.9 (the share still at or above 0.01 IU/mL; Kitamura et al.
#' 2022, Hammarlund et al. 2016). The pertussis rows tagged `DTP`
#' come from studies of acellular vaccine. The rows tagged `DTwP` are the primary series of whole-cell vaccine, used
#' where the country's schedule is whole-cell (see [select_pertussis_vaccine()]): the same protection as acellular
#' (WHO position paper 2015) with the waning durations doubled (acellular priming roughly doubled the odds of pertussis
#' against whole-cell priming, Schwartz et al. 2016; vaccine immunity lasts 4 to 12 years, Wendelboe et al. 2005).
#' These whole-cell values are provisional, meant to be estimated by fitting to serosurveys. Sources of the other rows
#' are in the second sheet of `inst/extdata/data-raw/vaccine_protection.xlsx`; the `source` column says which.
#'
#' @format A data frame with columns:
#' - vaccine: Vaccine name (`DTwP`: whole-cell pertussis primary series)
#' - disease: Disease name
#' - parameter: Parameter name
#' - value: Value of parameter
#' - unit: Unit of measurement
#' - dose: Dose number
#' - source: Source of the row
#' @source Literature estimates from peer-reviewed sources
"vaccine_parameters"

#' Disease Natural History Parameters
#'
#' Epidemiological parameters such as R0, incubation period, infectious period, and duration of immunity for key diseases.
#'
#' A `natural immunity waning period` of 0 means lifelong infection immunity: measles, and diphtheria (set by
#' `data-raw/immunity_parameters.R`; Galazka 2000, Swart et al. 2016). Pertussis infection immunity lasts 10 years.
#'
#' @format A data frame with columns:
#' - disease: Disease name
#' - parameter: Parameter name
#' - value: Value of parameter
#' - unit: Unit
#' - comment: Notes or source details
#' @source Literature estimates from peer-reviewed sources
"disease_parameters"

#' Country and Territory ISO3 Codes
#'
#' A reference dataset of countries and territories used within the PREVAIL package.
#' This dataset links human-readable location names (e.g., "Kenya", "Occupied Palestinian Territory")
#' to their corresponding ISO3 codes (e.g., "KEN", "PSE").
#'
#' This is typically used for mapping model inputs, internal datasets, and plotting functions to the correct
#' country code format.
#'
#' @format A data frame with two columns:
#' \describe{
#'   \item{location}{A character vector containing country or territory names in English.}
#'   \item{iso}{A 3-letter ISO 3166-1 alpha-3 code as a character vector.}
#' }
#'
#' @examples
#' head(PREVAIL_locations)
#' PREVAIL_locations[PREVAIL_locations$iso == "KEN", ]
#'
#' @source Internal compilation for use within the PREVAIL framework
"PREVAIL_locations"

#' Names of Data Objects Included in the PREVAIL Package
#'
#' Provides the names of datasets included in the PREVAIL package. Useful for users to quickly reference and access internal data resources.
#'
#' @format A character vector with 13 elements:
#' \describe{
#'   \item{contact_matricies}{Contact matrices describing mixing patterns between age groups.}
#'   \item{disease_parameters}{Disease-specific parameters used in transmission modeling.}
#'   \item{fertility}{Fertility rates data.}
#'   \item{full_disease_df}{Complete dataframe containing disease metadata and parameters.}
#'   \item{migration}{Migration data including numbers and distributions.}
#'   \item{mortality}{Mortality rate data.}
#'   \item{population_all}{Total population data by age and location.}
#'   \item{population_female}{Female-specific population data by age and location.}
#'   \item{routine_vaccination_data}{Data on routine vaccination coverage.}
#'   \item{sia_vaccination}{Data on supplementary immunization activities (SIAs).}
#'   \item{vaccination_pre1980}{Historical vaccination data prior to 1980.}
#'   \item{vaccination_schedule}{Recommended vaccination schedules.}
#'   \item{vaccine_parameters}{Parameters describing vaccine characteristics and efficacy.}
#' }
#'
#' @source PREVAIL internal datasets
"rds_names"

#' WHO Supplementary Immunization Activities (SIA) Vaccination Data
#'
#' A dataset containing details of Supplementary Immunization Activities (SIAs) compiled by the World Health Organization (WHO). This data records vaccine campaign activities, coverage, and targeted cohorts for various diseases across countries.
#'
#' @format A data frame with the following columns:
#' \describe{
#'   \item{\code{d_v_a_id}}{Numeric. Vaccine identifier code.}
#'   \item{\code{country}}{Character. ISO 3-letter country code.}
#'   \item{\code{year}}{Numeric. Year when the vaccination activity occurred.}
#'   \item{\code{age}}{Numeric. Targeted age group for vaccination.}
#'   \item{\code{fvps}}{Numeric. Number of fully vaccinated persons.}
#'   \item{\code{cohort}}{Numeric. Total population cohort targeted for vaccination.}
#'   \item{\code{coverage}}{Numeric. Vaccination coverage as a proportion of the targeted cohort.}
#'   \item{\code{source}}{Character. Source of vaccination data (e.g., SIA).}
#'   \item{\code{disease}}{Character. Name of the targeted disease.}
#'   \item{\code{vaccine}}{Character. Vaccine used in the campaign.}
#'   \item{\code{activity}}{Character. Type of vaccination activity (e.g., campaign, catch-up).}
#' }
#'
#' @examples
#' head(WHO_vaccination_sia)
#'
#' @source World Health Organization (WHO) SIA database.
"WHO_vaccination_sia"

