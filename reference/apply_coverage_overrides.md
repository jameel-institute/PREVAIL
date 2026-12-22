# Documented Coverage Overrides From 1980

Replaces WUENIC coverage of a dose with a documented antigen-specific
series where WUENIC does not measure the antigen being modelled. The
rows come from
[vaccination_overrides](https://jameel-institute.github.io/PREVAIL/reference/vaccination_overrides.md):
values are interpolated linearly between the anchor years and used from
the first anchor year to `override_to`. Where the override raises
coverage, WUENIC takes over from the first year it reaches the override
(they have met); where it lowers coverage (no vaccine given), WUENIC
takes over only at `override_to`.

## Usage

``` r
apply_coverage_overrides(processed_vaccination, overrides, disease, iso)
```

## Arguments

- processed_vaccination:

  Routine coverage (percent) with columns `year`, `dose_order` and
  `coverage`.

- overrides:

  Table like
  [vaccination_overrides](https://jameel-institute.github.io/PREVAIL/reference/vaccination_overrides.md).

- disease:

  Disease name (lowercase).

- iso:

  3-letter ISO country code.

## Value

`processed_vaccination` with the overridden rows replaced.
