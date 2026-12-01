# Recent Doses by Single Year of Age

The share of each single year of age that received a dose (routine or
campaign) in the past 1, 2 and 5 years, at the start of each of
\`years\`. Time since a dose is lost in the model's strata, which wane
at a constant rate, so it is computed from the same inputs the model
uses: routine coverage by dose and year, the scheduled age of each dose,
campaign coverage by year and age, and the coverage accuracy (applied to
the odds of each dose, as in the model).

## Usage

``` r
recent_doses(params, years, windows = c(1, 2, 5), max_age = 100)
```

## Arguments

- params:

  Parameter list from \[custom_data_process_wrapper()\] (with its
  \`history\` element).

- years:

  Years at whose start the shares are computed.

- windows:

  Windows in years. Default 1, 2 and 5.

- max_age:

  Oldest single year of age. Default 100.

## Value

A data frame with columns \`year\`, \`age\` (0 to \`max_age\`) and, for
each window \`w\`, \`dose\_\<w\>y\`; for pertussis also \`ap\_\<w\>y\`
and \`wp\_\<w\>y\`.

## Details

Someone aged \`a\` at the start of year \`Y\` is taken to be \`a + 0.5\`
years old. A routine dose scheduled at age \`s\` was given \`a + 0.5 -
s\` years ago, in the year that many years before \`Y\`, and is recent
if that is more than 0 and at most the window. Doses form a chain, so
the share with a recent routine dose is the cumulative coverage of the
earliest recent dose. A campaign in year \`y\` reached those it covered
at that age \`Y - y - 0.5\` years ago. Routine and campaign doses are
taken as independent.

For pertussis, doses are also split by vaccine: whole-cell before the
country's switch to acellular vaccine for infants
(\[pertussis_ap_history\]), the country's current type from then on (and
in every year where no switch year is documented), and boosters by the
product in the schedule where it names one type (DTaP and Tdap are
acellular). The model itself uses one set of pertussis vaccine
parameters for every year.
