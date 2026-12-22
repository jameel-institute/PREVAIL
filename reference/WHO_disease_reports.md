# WHO Global Reported Cases of Vaccine-Preventable Diseases (1980–2025)

Annual country-level case reports for vaccine-preventable diseases
collected by WHO via the Joint Reporting Form (2025 values provisional).
Built by `data-raw/WHO_disease_reports.R` from the portal export of 2
December 2026.

## Usage

``` r
WHO_disease_reports
```

## Format

A data frame with columns:

- iso3: 3-digit ISO country code

- name: Country or territory name

- year: Year of report

- disease_short: Short disease name

- disease_description: Full description of disease

- cases: Number of reported cases

## Source

WHO Immunization Dashboard: https://immunizationdata.who.int/
