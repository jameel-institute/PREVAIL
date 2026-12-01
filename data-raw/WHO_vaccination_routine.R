# Builds WHO_vaccination_routine: routine coverage (WUENIC, official and administrative) for the doses PREVAIL uses.
# Run from the package root: source("data-raw/WHO_vaccination_routine.R")
# Input: inst/extdata/data-raw/coverage-data.xlsx, the WHO immunization data portal coverage export
# (https://srhdpeuwpubsa-geecgzbpd5h0fueu.z01.azurefd.net/whdh/WIISE/export/coverage-data.xlsx).
library(readxl)
library(janitor)
library(dplyr)

raw <- read_excel("inst/extdata/data-raw/coverage-data.xlsx") %>% clean_names()
abbreviations <- read.csv("inst/extdata/data-raw/vaccine_abbreviations_diseases.csv")

# WHO dose codes kept, and the dose order each one gives
dose_order <- c(DIPHCV4 = 1, DIPHCV5 = 2, DIPHCV6 = 3, DTPCV1 = 1, DTPCV3 = 3, IPV1 = 1, IPV1_FRAC = 1,
                IPV2_FRAC = 2, MCV1 = 1, MCV2 = 2, MEN_A_CONJ = 1, MEN_ACYW_CONJ = 1, MENACYW_C = 1,
                MENB_C = 1, POL3 = 3, RCV1 = 1)

WHO_vaccination_routine <- raw %>%
  select(iso3 = code, area = name, year, vaccine = antigen, vaccine_description = antigen_description,
         coverage_category, coverage_description = coverage_category_description, coverage) %>%
  filter(vaccine %in% names(dose_order), coverage_category %in% c("ADMIN", "OFFICIAL", "WUENIC")) %>%
  left_join(abbreviations, by = c("vaccine" = "Abbreviation")) %>%
  mutate(dose_order = unname(dose_order[vaccine])) %>%
  rename(disease = Disease) %>%
  select(iso3, area, year, vaccine, vaccine_description, coverage_category, coverage_description, coverage,
         dose_order, disease) %>%
  as.data.frame()

save(WHO_vaccination_routine, file = "data/WHO_vaccination_routine.rda", compress = "bzip2")
