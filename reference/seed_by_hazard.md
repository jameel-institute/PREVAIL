# Place a Year's Case-Driven Infections by an Age-Specific Hazard

Under \`transmission_history = "reported_cases_only"\`, after
transmission is switched off each year's infections are the reported
cases divided by the reporting fraction, placed on 1 January. They are
placed by an annual hazard that follows the contact matrix: in age group
\`a\` and vaccination stratum \`v\` \$\$x\_{av} = S^{eff}\_{av} (1 -
e^{-\lambda f_a}), \quad S^{eff}\_{av} = S\_{av} (1 - m\_{av}) (1 -
p_a),\$\$ with \`m\` vaccine protection, \`p\` maternal protection, and
relative force of infection \$\$f_a = \sum_j C\_{aj} S^{eff}\_j /
N_j,\$\$ the contacts of age \`a\` weighted by the effective susceptible
share of each age (where infection would be circulating). \\\lambda\\ is
solved so that the infections add up to the number asked for. Where even
infecting every effective susceptible falls short, all of them are
infected and the year is flagged as saturated. Nobody protected by
vaccine or maternal antibody is infected: the cap is \\S (1 - m)(1 -
p)\\, not \`S\`.

## Usage

``` r
seed_by_hazard(S, protection, maternal, contact_matrix, N, requested)
```

## Arguments

- S:

  Susceptibles by age group and stratum (matrix, or array with a third
  risk dimension).

- protection:

  Vaccine protection, the same shape as \`S\`.

- maternal:

  Maternal protection by age group (one value or one per age group).

- contact_matrix:

  The model's contact matrix.

- N:

  Population by age group.

- requested:

  Number of infections to place.

## Value

A list with \`infections\` (whole numbers, the shape of \`S\`),
\`requested\`, \`placed\`, \`saturated\` (logical) and \`lambda\`
(\`Inf\` when saturated).

## Details

Up to 0.2.0.9000 the infections were placed in proportion to \\S (1 -
m)\\ in every age group (the same hazard at every age, maternal
protection ignored), each capped at \`S\`, so infections landed at the
wrong ages (IND measles 1995-2005: 40% under five, against 86% in the
same model's own dynamics in the 1970s) and saturated years infected
vaccine-protected people.

Fractional infections are rounded so that they add up to the rounded
total (each cell is rounded up or down, and never above its whole number
of susceptibles), so a cell may take one more than its effective
susceptibles.
