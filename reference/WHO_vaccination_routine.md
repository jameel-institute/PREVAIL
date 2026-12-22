# WHO Routine Infant Immunization Coverage (WUENIC)

Routine immunization coverage estimates (WUENIC) by country, vaccine,
dose, and year, with the administrative and official figures that
countries report. WUENIC covers 1980-2025 (the July 2026 revision); the
other figures also run to 2025. Built by
`data-raw/WHO_vaccination_routine.R`.

## Usage

``` r
WHO_vaccination_routine
```

## Format

A data frame with columns:

- iso3: 3-digit ISO code

- area: Country or territory

- vaccine: Vaccine name

- vaccine_description: Description of vaccine

- coverage_category: Type of coverage

- coverage_description: Coverage description

- coverage: Coverage percent

- dose_order: Order of dose

- disease: Disease

## Source

WHO Immunization Dashboard: https://immunizationdata.who.int/global;
WHO/UNICEF Estimates of National Immunization Coverage, 2025 revision
(released 15 July 2026), coverage-data.xlsx export
https://srhdpeuwpubsa-geecgzbpd5h0fueu.z01.azurefd.net/whdh/WIISE/export/coverage-data.xlsx
