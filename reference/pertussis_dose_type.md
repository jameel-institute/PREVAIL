# Pertussis Vaccine Type of a Dose

Whole-cell before the country's switch to acellular vaccine for infants
([pertussis_ap_history](https://jameel-institute.github.io/PREVAIL/reference/pertussis_ap_history.md));
from then on (and in every year where no switch year is documented) a
booster takes the type of the product in the schedule where it names one
(DTaP and Tdap are acellular), and every other dose the country's
current type.

## Usage

``` r
pertussis_dose_type(dose, year, switch_year, booster_codes, current)
```

## Arguments

- dose:

  Dose number (4 onwards are boosters).

- year:

  Year the dose was given.

- switch_year:

  First year of acellular infant vaccine, or `NULL`/`NA` if not
  documented.

- booster_codes:

  Vaccine codes of the boosters in the schedule (doses 4 onwards).

- current:

  Current type, `"ap"` or `"wp"`.

## Value

`"ap"` or `"wp"`.
