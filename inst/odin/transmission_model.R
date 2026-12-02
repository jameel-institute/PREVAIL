# ------------------------------------------------------------------------------
# GENERAL CODE COMMENTS
# ------------------------------------------------------------------------------

# There are a few aspects to this code which might require further evaluation for those not experienced with Odin models.
# A few examples of these will be documented here.

# --------------------------
# Why is the value being sampled in a Binomial(value, probability) call often first evaluated to see whether it is 0 or lower? I.e. if (S_available[i, j, k] <= 0) 0
# --------------------------
# If an object in the Binomial() call is below 0, it will cause an error in Odin and lead to it crashing. Evaluating to see if the value is below 0, and providing the value of 0 rather than using Binomial() avoids this error.

# --------------------------
# Why is the probability being sampled in a Binomial(value, probability) wrapped with a min/max? I.e. Binomial(S_available[i, j, k], max(min(lambda[i, j, k], 1), 0))
# --------------------------
#If a Binomial value is sampled with a value below 0 or above 1 it will cause an error in Odin. Wrapping with min/max stops this from occurring and crashing Odin.

# --------------------------
# Why are
# --------------------------









# ------------------------------------------------------------------------------
# INITIAL COMPARTMENT VALUES
# ------------------------------------------------------------------------------

# Set the initial state for all compartments (S, E, I, R, Is, Rc) using input parameters or zeros.
initial(S[, , ])  <- S0[i, j, k]           # Susceptible: initialised from input
initial(E[, , ])  <- 0                     # Exposed: no one exposed at t = 0
initial(I[, , ])  <- I0[i, j, k]           # Infectious: initialised from input
initial(R[, , ])  <- Rpop0[i, j, k]        # Recovered (non-severe): from prior immunity
initial(Is[, , ]) <- 0                     # Infectious (severe): starts at 0
initial(Rc[, , ]) <- 0                     # Recovered with complications: starts at 0

# ------------------------------------------------------------------------------
# COMPARTMENT UPDATES
# ------------------------------------------------------------------------------
# Update the state of each compartment at every timestep, accounting for infection, aging, vaccination, waning, migration, and death.
# S: Susceptible
update(S[, , ]) <- max(S[i, j, k] + waning_R[i, j, k] + waning_Rc[i, j, k] + aging_into_S[i, j, k] - aging_out_of_S[i, j, k] - lambda_S[i, j, k] - S_death[i, j, k] + migration_S[i, j, k] * pos_neg_migration + vaccinating_into_S[i, j, k] - vaccinating_out_of_S[i, j, k] + waning_to_S_long[i, j, k] + waning_to_S_unvaccinated[i, j, k] - waning_from_S_short[i, j, k] - waning_from_S_long[i, j, k] - seeded_actual[i, j, k], 0)

# E: Exposed
update(E[, , ]) <- max(E[i, j, k] + lambda_S[i, j, k] + seeded_actual[i, j, k] - incubated[i, j, k] + aging_into_E[i, j, k] - aging_out_of_E[i, j, k] - E_death[i, j, k] + migration_E[i, j, k] * pos_neg_migration + vaccinating_into_E[i, j, k] - vaccinating_out_of_E[i, j, k] + waning_to_E_long[i, j, k] + waning_to_E_unvaccinated[i, j, k] - waning_from_E_short[i, j, k] - waning_from_E_long[i, j, k], 0)

# I: Infectious (non-severe)
update(I[, , ]) <- max(I[i, j, k] + into_I[i, j, k] + aging_into_I[i, j, k] - aging_out_of_I[i, j, k] - recovered_I_to_R[i, j, k] - I_death[i, j, k] + migration_I[i, j, k] * pos_neg_migration + vaccinating_into_I[i, j, k] - vaccinating_out_of_I[i, j, k] + waning_to_I_long[i, j, k] + waning_to_I_unvaccinated[i, j, k] - waning_from_I_short[i, j, k] - waning_from_I_long[i, j, k], 0)

# R: Recovered (non-severe)
update(R[, , ]) <- max(R[i, j, k] + recovered_I_to_R[i, j, k] + recovered_Is_to_R[i, j, k] - waning_R[i, j, k] + aging_into_R[i, j, k] - aging_out_of_R[i, j, k] - R_death[i, j, k] + migration_R[i, j, k] * pos_neg_migration + vaccinating_into_R[i, j, k] - vaccinating_out_of_R[i, j, k] + waning_to_R_long[i, j, k] + waning_to_R_unvaccinated[i, j, k] - waning_from_R_short[i, j, k] - waning_from_R_long[i, j, k], 0)

# Is: Infectious (severe)
update(Is[, , ]) <- max(Is[i, j, k] + into_Is[i, j, k] - recovered_from_Is[i, j, k] + aging_into_Is[i, j, k] - aging_out_of_Is[i, j, k] - Is_death[i, j, k] + migration_Is[i, j, k] * pos_neg_migration + vaccinating_into_Is[i, j, k] - vaccinating_out_of_Is[i, j, k] + waning_to_Is_long[i, j, k] + waning_to_Is_unvaccinated[i, j, k] - waning_from_Is_short[i, j, k] - waning_from_Is_long[i, j, k], 0)

# Rc: Recovered with complications
update(Rc[, , ]) <- max(Rc[i, j, k] + recovered_Is_to_Rc[i, j, k] - waning_Rc[i, j, k] + aging_into_Rc[i, j, k] - aging_out_of_Rc[i, j, k] - Rc_death[i, j, k] + migration_Rc[i, j, k] * pos_neg_migration + vaccinating_into_Rc[i, j, k] - vaccinating_out_of_Rc[i, j, k] + waning_to_Rc_long[i, j, k] + waning_to_Rc_unvaccinated[i, j, k] - waning_from_Rc_short[i, j, k] - waning_from_Rc_long[i, j, k], 0)

# ------------------------------------------------------------------------------
# SEROSURVEY OBSERVATION MODEL
# ------------------------------------------------------------------------------
# Define the likelihood function for observed seroprevalence using a Poisson distribution, based on model-derived seropositive proportions.
# Observed seropositivity by age group (e.g. from survey data)
serosurvey[] <- data()

# Likelihood: observed seropositives ~ Poisson(expected)
serosurvey[] ~ Poisson(seropositive[i])

# ------------------------------------------------------------------------------
# ENTERING AND EXITING COMPARTMENTS
# ------------------------------------------------------------------------------
# Define transition flows into and out of compartments: infection, progression, recovery, seeding, background and disease-specific mortality.
# -- Available population for transitions (post-waning + migration) --

S_available[, , ]  <- S_after_waning[i, j, k]  + migration_S[i, j, k] * pos_neg_migration
E_available[, , ]  <- E_after_waning[i, j, k]  + migration_E[i, j, k] * pos_neg_migration
I_available[, , ]  <- I_after_waning[i, j, k]  + migration_I[i, j, k] * pos_neg_migration
R_available[, , ]  <- R_after_waning[i, j, k]  + migration_R[i, j, k] * pos_neg_migration
Rc_available[, , ] <- Rc_after_waning[i, j, k] + migration_Rc[i, j, k] * pos_neg_migration
Is_available[, , ] <- Is_after_waning[i, j, k] + migration_Is[i, j, k] * pos_neg_migration

# -- Infections and progression --

# Force of infection applied to susceptible individuals
lambda_S[, , ] <- if (S_available[i, j, k] <= 0) 0 else
  Binomial(S_available[i, j, k], max(min(lambda[i, j, k], 1), 0))

# Exposed individuals incubate into infection
incubated[, , ] <- if (E_available[i, j, k] <= 0) 0 else
  Binomial(E_available[i, j, k], max(min(incubation_rate, 1), 0))

# I → R (recovery from non-severe)
recovered_I_to_R[, , ] <- if (I_available[i, j, k] <= 0) 0 else
  Binomial(I_available[i, j, k], max(min(recovery_rate, 1), 0))

# Is → R + Rc (recovery from severe)
recovered_from_Is[, , ] <- if (Is_available[i, j, k] <= 0) 0 else
  Binomial(Is_available[i, j, k], max(min(severe_recovery_rate, 1), 0))

# -- Deaths from background and disease --
S_death[, , ] <- if (S_available[i, j, k] <= 0) 0 else
  Binomial(S_available[i, j, k], max(min(background_death[i, k], 1), 0))

E_death[, , ] <- if (E_available[i, j, k] <= 0) 0 else
  Binomial(E_available[i, j, k], max(min(background_death[i, k], 1), 0))

I_death[, , ] <- if (I_available[i, j, k] <= 0) 0 else
  Binomial(I_available[i, j, k], max(min(background_death[i, k], 1), 0) + max(cfr_normal[i, j, k], 0))

R_death[, , ] <- if (R_available[i, j, k] <= 0) 0 else
  Binomial(R_available[i, j, k], max(min(background_death[i, k], 1), 0))

Is_death[, , ] <- if (Is_available[i, j, k] <= 0) 0 else
  Binomial(Is_available[i, j, k], max(min(background_death[i, k], 1), 0) + max(cfr_severe[i, j, k], 0))

Rc_death[, , ] <- if (Rc_available[i, j, k] <= 0) 0 else
  Binomial(Rc_available[i, j, k], max(min(background_death[i, k], 1), 0))

# -- Waning of natural immunity --
waning_R[, , ]  <- if (R_after_aging[i, j, k] <= 0) 0 else
  Binomial(R_after_aging[i, j, k], max(min(natural_immunity_waning, 1), 0))

waning_Rc[, , ] <- if (Rc_after_aging[i, j, k] <= 0) 0 else
  Binomial(Rc_after_aging[i, j, k], max(min(natural_immunity_waning, 1), 0))

# -- Split incubated into mild vs severe --
into_I[, , ] <- if (incubated[i, j, k] <= 0) 0 else
  Binomial(incubated[i, j, k], max(min(1 - prop_severe[i, j, k], 1), 0))

into_Is[, , ] <- if (incubated[i, j, k] - into_I[i, j, k] <= 0) 0 else
  incubated[i, j, k] - into_I[i, j, k]

# -- Split recovery from severe infection into Rc vs R --
recovered_Is_to_R[, , ] <- if (recovered_from_Is[i, j, k] <= 0) 0 else
  Binomial(recovered_from_Is[i, j, k], max(min(1 - prop_complications[i, j, k], 1), 0))

recovered_Is_to_Rc[, , ] <- if(recovered_Is_to_R[i, j, k] >= recovered_from_Is[i, j, k]) 0 else recovered_from_Is[i, j, k] - recovered_Is_to_R[i, j, k]

# ------------------------------------------------------------------------------
# STEP 1: AGING — Individuals transition from one age group to the next
# ------------------------------------------------------------------------------
#Compute aging flows and post-aging compartment states for all modelled compartments.

# Susceptible (S)
# Ageing is sampled, so that whole people move between age groups (with a fixed fraction, parts of people were left in E and I that could never recover or age)
aging_out_of_S[, , ] <- if(S[i, j, k] <= 0 || aging_rate[i] <= 0) 0 else Binomial(S[i, j, k], max(min(aging_rate[i], 1), 0))
# The only way to age into the first age group is by being born into the unvaccinated Susceptible compartment
aging_into_S[1, 1, ]              <- sum(Births)
# Those ageing into an age group are those who aged out of the one before
aging_into_S[2:n_age, , ]         <- aging_out_of_S[i - 1, j, k]
S_after_aging[, , ]               <- max(S[i, j, k] + aging_into_S[i, j, k] - aging_out_of_S[i, j, k], 0)

# Exposed (E)
aging_out_of_E[, , ] <- if(E[i, j, k] <= 0 || aging_rate[i] <= 0) 0 else Binomial(E[i, j, k], max(min(aging_rate[i], 1), 0))
aging_into_E[2:n_age, , ]         <- aging_out_of_E[i - 1, j, k]
E_after_aging[, , ]               <- max(E[i, j, k] + aging_into_E[i, j, k] - aging_out_of_E[i, j, k], 0)

# Infectious (I)
aging_out_of_I[, , ] <- if(I[i, j, k] <= 0 || aging_rate[i] <= 0) 0 else Binomial(I[i, j, k], max(min(aging_rate[i], 1), 0))
aging_into_I[2:n_age, , ]         <- aging_out_of_I[i - 1, j, k]
I_after_aging[, , ]               <- max(I[i, j, k] + aging_into_I[i, j, k] - aging_out_of_I[i, j, k], 0)

# Recovered (R)
aging_out_of_R[, , ] <- if(R[i, j, k] <= 0 || aging_rate[i] <= 0) 0 else Binomial(R[i, j, k], max(min(aging_rate[i], 1), 0))
aging_into_R[2:n_age, , ]         <- aging_out_of_R[i - 1, j, k]
R_after_aging[, , ]               <- max(R[i, j, k] + aging_into_R[i, j, k] - aging_out_of_R[i, j, k], 0)

# Severe Infectious (Is)
aging_out_of_Is[, , ] <- if(Is[i, j, k] <= 0 || aging_rate[i] <= 0) 0 else Binomial(Is[i, j, k], max(min(aging_rate[i], 1), 0))
aging_into_Is[2:n_age, , ]         <- aging_out_of_Is[i - 1, j, k]
Is_after_aging[, , ]               <- max(Is[i, j, k] + aging_into_Is[i, j, k] - aging_out_of_Is[i, j, k], 0)

# Recovered with Complications (Rc)
aging_out_of_Rc[, , ] <- if(Rc[i, j, k] <= 0 || aging_rate[i] <= 0) 0 else Binomial(Rc[i, j, k], max(min(aging_rate[i], 1), 0))
aging_into_Rc[2:n_age, , ]         <- aging_out_of_Rc[i - 1, j, k]
Rc_after_aging[, , ]               <- max(Rc[i, j, k] + aging_into_Rc[i, j, k] - aging_out_of_Rc[i, j, k], 0)

# ------------------------------------------------------------------------------
# STEP 2: VACCINATION — Apply vaccination after aging
# ------------------------------------------------------------------------------
#Apply stochastic or deterministic vaccination transitions between vaccination strata for each compartment.
#Vaccination happens at a constant daily rate across the whole age group (see coverage_to_daily_rate()), so with five-year age groups an infant dose is given from birth to age 5.

# Susceptible (S)
#Here we ensure that those being vaccinated out of the compartment have individuals in it (S_after_aging[i, j, k] <= 0), the probability is more than 0 (vaccination_prop[i, j, k] <= 0), and that vaccination can occur in the specified compartment (i.e we dont vaccine someone already in the highest vaccination compartment as they are already max vaccinated)
vaccinating_out_of_S[, , ] <- if (
  n_vacc == 1 || j >= n_vacc - 1 || S_after_aging[i, j, k] <= 0 || vaccination_prop[i, j, k] <= 0
) 0 else if (stochastic_vaccination == 1) Binomial(S_after_aging[i, j, k], max(min(vaccination_prop[i, j, k], 1), 0)) else
  (S_after_aging[i, j, k] * max(min(vaccination_prop[i, j, k], 1), 0))

S_after_vaccination[, , ] <- S_after_aging[i, j, k] + vaccinating_into_S[i, j, k] - vaccinating_out_of_S[i, j, k]

# Exposed (E)
vaccinating_out_of_E[, , ] <- if (
  n_vacc == 1 || j >= n_vacc - 1 || E_after_aging[i, j, k] <= 0 || vaccination_prop[i, j, k] <= 0
) 0 else if (stochastic_vaccination == 1) Binomial(E_after_aging[i, j, k], max(min(vaccination_prop[i, j, k], 1), 0)) else
  (E_after_aging[i, j, k] * max(min(vaccination_prop[i, j, k], 1), 0))

E_after_vaccination[, , ] <- E_after_aging[i, j, k] + vaccinating_into_E[i, j, k] - vaccinating_out_of_E[i, j, k]

# Infectious (I)
vaccinating_out_of_I[, , ] <- if (
  n_vacc == 1 || j >= n_vacc - 1 || I_after_aging[i, j, k] <= 0 || vaccination_prop[i, j, k] <= 0
) 0 else if (stochastic_vaccination == 1) Binomial(I_after_aging[i, j, k], max(min(vaccination_prop[i, j, k], 1), 0)) else
  (I_after_aging[i, j, k] * max(min(vaccination_prop[i, j, k], 1), 0))

I_after_vaccination[, , ] <- I_after_aging[i, j, k] + vaccinating_into_I[i, j, k] - vaccinating_out_of_I[i, j, k]

# Recovered (R)
vaccinating_out_of_R[, , ] <- if (
  n_vacc == 1 || j >= n_vacc - 1 || R_after_aging[i, j, k] <= 0 || vaccination_prop[i, j, k] <= 0
) 0 else if (stochastic_vaccination == 1) Binomial(R_after_aging[i, j, k], max(min(vaccination_prop[i, j, k], 1), 0)) else
  (R_after_aging[i, j, k] * max(min(vaccination_prop[i, j, k], 1), 0))

R_after_vaccination[, , ] <- R_after_aging[i, j, k] + vaccinating_into_R[i, j, k] - vaccinating_out_of_R[i, j, k]

# Severe Infectious (Is)
vaccinating_out_of_Is[, , ] <- if (
  n_vacc == 1 || j >= n_vacc - 1 || Is_after_aging[i, j, k] <= 0 || vaccination_prop[i, j, k] <= 0
) 0 else if (stochastic_vaccination == 1) Binomial(Is_after_aging[i, j, k], max(min(vaccination_prop[i, j, k], 1), 0)) else
  (Is_after_aging[i, j, k] * max(min(vaccination_prop[i, j, k], 1), 0))

Is_after_vaccination[, , ] <- Is_after_aging[i, j, k] + vaccinating_into_Is[i, j, k] - vaccinating_out_of_Is[i, j, k]

# Recovered with Complications (Rc)
vaccinating_out_of_Rc[, , ] <- if (
  n_vacc == 1 || j >= n_vacc - 1 || Rc_after_aging[i, j, k] <= 0 || vaccination_prop[i, j, k] <= 0
) 0 else if (stochastic_vaccination == 1) Binomial(Rc_after_aging[i, j, k], max(min(vaccination_prop[i, j, k], 1), 0)) else
  (Rc_after_aging[i, j, k] * max(min(vaccination_prop[i, j, k], 1), 0))

Rc_after_vaccination[, , ] <- Rc_after_aging[i, j, k] + vaccinating_into_Rc[i, j, k] - vaccinating_out_of_Rc[i, j, k]

# --- Vaccination transitions INTO higher protection compartments ---

# Susceptible (S)
#The 1st compartment represents unvaccinated, and so people are not vaccinated into that. After this there are two vaccination compartments per dose, a short (odd number) and long (even number) term protection compartment
#Doses form one chain, so n_vacc = 2 x (number of doses) + 1. Measles has 2 doses (n_vacc = 5). Diphtheria and pertussis have the 3-dose primary series and then any booster doses in the country's schedule as doses 4 to 6 (n_vacc = 7 to 13): a booster is given to people in either stratum of the dose before it, like any later dose. Which doses there are, their protection and their waning are set in R (dtp_booster_schedule(), vaccine_strata_parameters()), not here
#The first two cannot be vaccinated into
vaccinating_into_S[, 1:2, ]     <- 0
#The 3rd compartment can only be increased by unvaccinated individuals
vaccinating_into_S[, 3, ]       <- if(vaccinating_out_of_S[i, 1, k] <= 0) 0 else vaccinating_out_of_S[i, 1, k]
#Here, individuals are vaccinated into the short term protection compartments (the odd numbers) and can come from those in a prior vaccine dose section in either the short (odd) or long (even) term protection compartments. I.e if you have had 1 dose already (in j = 2 or j = 3) then you can go into the 2nd dose short compartment (j = 5). No one can be directly vaccinated into the long (even) term compartments. The if statement here ensures assignment is accurate
vaccinating_into_S[, 4:n_vacc, ] <-
  if (j >= 5 && j %% 2 == 1 && j - 3 >= 1 && j - 2 >= 1 && j <= n_vacc)
    vaccinating_out_of_S[i, j - 2, k] + vaccinating_out_of_S[i, j - 3, k] else 0

# Exposed (E)
vaccinating_into_E[, 1:2, ]     <- 0
vaccinating_into_E[, 3, ]       <- if(vaccinating_out_of_E[i, 1, k] <= 0) 0 else vaccinating_out_of_E[i, 1, k]
vaccinating_into_E[, 4:n_vacc, ] <-
  if (j >= 5 && j %% 2 == 1 && j - 3 >= 1 && j - 2 >= 1 && j <= n_vacc)
    vaccinating_out_of_E[i, j - 2, k] + vaccinating_out_of_E[i, j - 3, k] else 0

# Infectious (I)
vaccinating_into_I[, 1:2, ]     <- 0
vaccinating_into_I[, 3, ]       <- if(vaccinating_out_of_I[i, 1, k] <= 0) 0 else vaccinating_out_of_I[i, 1, k]
vaccinating_into_I[, 4:n_vacc, ] <-
  if (j >= 5 && j %% 2 == 1 && j - 3 >= 1 && j - 2 >= 1 && j <= n_vacc)
    vaccinating_out_of_I[i, j - 2, k] + vaccinating_out_of_I[i, j - 3, k] else 0


# Recovered (R)
vaccinating_into_R[, 1:2, ]     <- 0
vaccinating_into_R[, 3, ]       <- if(vaccinating_out_of_R[i, 1, k] <= 0) 0 else vaccinating_out_of_R[i, 1, k]
vaccinating_into_R[, 4:n_vacc, ] <-
  if (j >= 5 && j %% 2 == 1 && j - 3 >= 1 && j - 2 >= 1 && j <= n_vacc)
    vaccinating_out_of_R[i, j - 2, k] + vaccinating_out_of_R[i, j - 3, k] else 0

# Severe Infectious (Is)
vaccinating_into_Is[, 1:2, ]     <- 0
vaccinating_into_Is[, 3, ]       <- if(vaccinating_out_of_Is[i, 1, k] <= 0) 0 else vaccinating_out_of_Is[i, 1, k]
vaccinating_into_Is[, 4:n_vacc, ] <-
  if (j >= 5 && j %% 2 == 1 && j - 3 >= 1 && j - 2 >= 1 && j <= n_vacc)
    vaccinating_out_of_Is[i, j - 2, k] + vaccinating_out_of_Is[i, j - 3, k] else 0

# Recovered with Complications (Rc)
vaccinating_into_Rc[, 1:2, ]     <- 0
vaccinating_into_Rc[, 3, ]       <- if(vaccinating_out_of_Rc[i, 1, k] <= 0) 0 else vaccinating_out_of_Rc[i, 1, k]
vaccinating_into_Rc[, 4:n_vacc, ] <-
  if (j >= 5 && j %% 2 == 1 && j - 3 >= 1 && j - 2 >= 1 && j <= n_vacc)
    vaccinating_out_of_Rc[i, j - 2, k] + vaccinating_out_of_Rc[i, j - 3, k] else 0

# ------------------------------------------------------------------------------
# STEP 3: WANING — Apply waning to the results after vaccination
# ------------------------------------------------------------------------------
# Apply biphasic waning transitions (short → long) to all compartments, modifying vaccination strata.
# Waning can  occur from a short (odd) to a long (even) compartment, or from a long (even) compartment to unvaccinated (j = 1)

# Susceptible (S)
#If the the vaccine compartment is odd, more than 1, and there are individuals left after vaccination, then sample for waning
waning_from_S_short[, , ] <- if (j %% 2 == 1 && j > 1 && S_after_vaccination[i, j, k] > 0)
  Binomial(S_after_vaccination[i, j, k], max(min(short_term_waning[i, j], 1), 0)) else 0
#Waning from long occurs if the vaccine compartment is even, more than 1, and there are individuals in the above compartment
waning_to_S_long[, 1:(n_vacc - 1), ] <- if (j %% 2 == 0 && j > 1) waning_from_S_short[i, j + 1, k] else 0
#Waning occurs if the vaccine comarptment is even, more than 1 j is less than the n_vacc, and there are individuals
waning_from_S_long[, , ] <- if (j %% 2 == 0 && j > 1 && j <= n_vacc && S_after_vaccination[i, j, k] > 0)
  Binomial(S_after_vaccination[i, j, k], max(min(long_term_waning[i, j], 1), 0)) else 0
#Waning to unvaccinated can only come to j = 1, from the long-term compartment of any dose (as for the other compartments)
waning_to_S_unvaccinated[, , ] <- if (j == 1) sum(waning_from_S_long[i, 2:n_vacc, k]) else 0
S_after_waning[, , ] <- S_after_vaccination[i, j, k] +
  waning_to_S_long[i, j, k] + waning_to_S_unvaccinated[i, j, k] -
  waning_from_S_short[i, j, k] - waning_from_S_long[i, j, k]

# Exposed (E)
waning_from_E_short[, , ] <- if (j %% 2 == 1 && j > 1 && E_after_vaccination[i, j, k] > 0)
  Binomial(E_after_vaccination[i, j, k], max(min(short_term_waning[i, j], 1), 0)) else 0
waning_to_E_long[, 1:(n_vacc - 1), ] <- if (j %% 2 == 0 && j > 1) waning_from_E_short[i, j + 1, k] else 0
waning_from_E_long[, , ] <- if (j %% 2 == 0 && j > 1 && E_after_vaccination[i, j, k] > 0)
  Binomial(E_after_vaccination[i, j, k], max(min(long_term_waning[i, j], 1), 0)) else 0
waning_to_E_unvaccinated[, , ] <- if (j == 1) sum(waning_from_E_long[i, 2:n_vacc, k]) else 0
E_after_waning[, , ] <- E_after_vaccination[i, j, k] +
  waning_to_E_long[i, j, k] + waning_to_E_unvaccinated[i, j, k] -
  waning_from_E_short[i, j, k] - waning_from_E_long[i, j, k]

# Infectious (I)
waning_from_I_short[, , ] <- if (j %% 2 == 1 && j > 1 && I_after_vaccination[i, j, k] > 0)
  Binomial(I_after_vaccination[i, j, k], max(min(short_term_waning[i, j], 1), 0)) else 0
waning_to_I_long[, 1:(n_vacc - 1), ] <- if (j %% 2 == 0 && j > 1) waning_from_I_short[i, j + 1, k] else 0
waning_from_I_long[, , ] <- if (j %% 2 == 0 && j > 1 && I_after_vaccination[i, j, k] > 0)
  Binomial(I_after_vaccination[i, j, k], max(min(long_term_waning[i, j], 1), 0)) else 0
waning_to_I_unvaccinated[, , ] <- if (j == 1) sum(waning_from_I_long[i, 2:n_vacc, k]) else 0
I_after_waning[, , ] <- I_after_vaccination[i, j, k] +
  waning_to_I_long[i, j, k] + waning_to_I_unvaccinated[i, j, k] -
  waning_from_I_short[i, j, k] - waning_from_I_long[i, j, k]

# Recovered (R)
waning_from_R_short[, , ] <- if (j %% 2 == 1 && j > 1 && R_after_vaccination[i, j, k] > 0)
  Binomial(R_after_vaccination[i, j, k], max(min(short_term_waning[i, j], 1), 0)) else 0
waning_to_R_long[, 1:(n_vacc - 1), ] <- if (j %% 2 == 0 && j > 1) waning_from_R_short[i, j + 1, k] else 0
waning_from_R_long[, , ] <- if (j %% 2 == 0 && j > 1 && R_after_vaccination[i, j, k] > 0)
  Binomial(R_after_vaccination[i, j, k], max(min(long_term_waning[i, j], 1), 0)) else 0
waning_to_R_unvaccinated[, , ] <- if (j == 1) sum(waning_from_R_long[i, 2:n_vacc, k]) else 0
R_after_waning[, , ] <- R_after_vaccination[i, j, k] +
  waning_to_R_long[i, j, k] + waning_to_R_unvaccinated[i, j, k] -
  waning_from_R_short[i, j, k] - waning_from_R_long[i, j, k]

# Severe Infectious (Is)
waning_from_Is_short[, , ] <- if (j %% 2 == 1 && j > 1 && Is_after_vaccination[i, j, k] > 0)
  Binomial(Is_after_vaccination[i, j, k], max(min(short_term_waning[i, j], 1), 0)) else 0
waning_to_Is_long[, 1:(n_vacc - 1), ] <- if (j %% 2 == 0 && j > 1) waning_from_Is_short[i, j + 1, k] else 0
waning_from_Is_long[, , ] <- if (j %% 2 == 0 && j > 1 && Is_after_vaccination[i, j, k] > 0)
  Binomial(Is_after_vaccination[i, j, k], max(min(long_term_waning[i, j], 1), 0)) else 0
waning_to_Is_unvaccinated[, , ] <- if (j == 1) sum(waning_from_Is_long[i, 2:n_vacc, k]) else 0
Is_after_waning[, , ] <- Is_after_vaccination[i, j, k] +
  waning_to_Is_long[i, j, k] + waning_to_Is_unvaccinated[i, j, k] -
  waning_from_Is_short[i, j, k] - waning_from_Is_long[i, j, k]

# Recovered with Complications (Rc)
waning_from_Rc_short[, , ] <- if (j %% 2 == 1 && j > 1 && Rc_after_vaccination[i, j, k] > 0)
  Binomial(Rc_after_vaccination[i, j, k], max(min(short_term_waning[i, j], 1), 0)) else 0
waning_to_Rc_long[, 1:(n_vacc - 1), ] <- if (j %% 2 == 0 && j > 1) waning_from_Rc_short[i, j + 1, k] else 0
waning_from_Rc_long[, , ] <- if (j %% 2 == 0 && j > 1 && Rc_after_vaccination[i, j, k] > 0)
  Binomial(Rc_after_vaccination[i, j, k], max(min(long_term_waning[i, j], 1), 0)) else 0
waning_to_Rc_unvaccinated[, , ] <- if (j == 1) sum(waning_from_Rc_long[i, 2:n_vacc, k]) else 0
Rc_after_waning[, , ] <- Rc_after_vaccination[i, j, k] +
  waning_to_Rc_long[i, j, k] + waning_to_Rc_unvaccinated[i, j, k] -
  waning_from_Rc_short[i, j, k] - waning_from_Rc_long[i, j, k]

# ------------------------------------------------------------------------------
# STEP 4: MIGRATION — Adjust population by movement between risk groups
# ------------------------------------------------------------------------------

# Apply population migration based on user-defined volumes and stratified weights across compartments.
# Interpolated migration inputs
migration <- interpolate(tt_migration, migration_in_number, "constant")               # migration volume per stratum
migration_distribution <- interpolate(tt_migration, migration_distribution_values, "constant")  # compartment split weights

# Determine migration direction and magnitude
pos_neg_migration <- if (sum(migration) < 0) -1 else 1
migration_adjusted[, , ] <- migration[i, j, k] * pos_neg_migration

# Susceptible (S)
sum_S <- sum(S)
# Work out the proportion of migration that S should represent
migration_prop_S <- if(N <= 0) 0 else sum_S/N
#Sample the proportional number of migration that should go into S
migration_occuring_S <- if (migration_distribution[1] <= 0 || sum_S <= 0) 0 else
  Binomial(sum(migration_adjusted), max(min(migration_prop_S, 1), 0))
#Assign the migration to the current demographic makeup of S (maintain age, vaccination and risk distribution overall)
migration_S[, , ] <- if (migration_occuring_S <= 0 || sum_S <= 0) 0 else
  Binomial(migration_occuring_S, S[i, j, k]/max(sum_S, 1e-12))

# Exposed (E)
sum_E <- sum(E)
migration_prop_E <- if(N <= 0) 0 else sum_E/N
migration_occuring_E <- if (migration_distribution[1] <= 0 || sum_E <= 0) 0 else
  Binomial(sum(migration_adjusted), max(min(migration_prop_E, 1), 0))
migration_E[, , ] <- if (migration_occuring_E <= 0 || sum_E <= 0) 0 else
  Binomial(migration_occuring_E, E[i, j, k]/max(sum_E, 1e-12))

# Infectious (I)
sum_I <- sum(I)
migration_prop_I <- if(N <= 0) 0 else sum_I/N
migration_occuring_I <- if (migration_distribution[1] <= 0 || sum_I <= 0) 0 else
  Binomial(sum(migration_adjusted), max(min(migration_prop_I, 1), 0))
migration_I[, , ] <- if (migration_occuring_I <= 0 || sum_I <= 0) 0 else
  Binomial(migration_occuring_I, I[i, j, k]/max(sum_I, 1e-12))

# Recovered (R)
sum_R <- sum(R)
migration_prop_R <- if(N <= 0) 0 else sum_R/N
migration_occuring_R <- if (migration_distribution[1] <= 0 || sum_R <= 0) 0 else
  Binomial(sum(migration_adjusted), max(min(migration_prop_R, 1), 0))
migration_R[, , ] <- if (migration_occuring_R <= 0 || sum_R <= 0) 0 else
  Binomial(migration_occuring_R, R[i, j, k]/max(sum_R, 1e-12))

# Severe Infectious (Is)
sum_Is <- sum(Is)
migration_prop_Is <- if(N <= 0) 0 else sum_Is/N
migration_occuring_Is <- if (migration_distribution[1] <= 0 || sum_Is <= 0) 0 else
  Binomial(sum(migration_adjusted), max(min(migration_prop_Is, 1), 0))
migration_Is[, , ] <- if (migration_occuring_Is <= 0 || sum_Is <= 0) 0 else
  Binomial(migration_occuring_Is, Is[i, j, k]/max(sum_Is, 1e-12))

# Recovered with Complications (Rc)
sum_Rc <- sum(Rc)
migration_prop_Rc <- if(N <= 0) 0 else sum_Rc/N
migration_occuring_Rc <- if (migration_distribution[1] <= 0 || sum_Rc <= 0) 0 else
  Binomial(sum(migration_adjusted), max(min(migration_prop_Rc, 1), 0))
migration_Rc[, , ] <- if (migration_occuring_Rc <= 0) 0 else
  Binomial(migration_occuring_Rc, Rc[i, j, k]/max(sum_Rc, 1e-12))

# ------------------------------------------------------------------------------
# USER PARAMETERS — All parameters passed into the model
# ------------------------------------------------------------------------------
# Declare all user-defined input parameters, grouped by theme (e.g. structure, disease progression, transmission, vaccination, demography, etc).

# -- 1. MODEL STRUCTURE AND DIMENSIONS --
n_age  <- parameter(type = "integer")   # Number of age groups
n_vacc <- parameter(type = "integer")   # Number of vaccination strata
n_risk <- parameter(type = "integer")   # Number of risk groups

# -- 2. INITIAL CONDITIONS --
S0     <- parameter(type = "integer")    # Initial susceptible population [dim1 = n_age x n_vacc x n_risk]
I0     <- parameter(type = "integer")    # Initial infectious population [same dims]
Rpop0  <- parameter(type = "integer")    # Initial recovered population [same dims]

# -- 3. DISEASE NATURAL HISTORY PARAMETERS --
incubation_rate         <- parameter()  # Rate of progression from E to I
recovery_rate           <- parameter()  # Recovery rate from I (non-severe)
natural_immunity_waning <- parameter()  # Waning rate for natural immunity (R, Rc)
prop_severe             <- parameter()  # Proportion of infections that are severe (I → Is)
severe_recovery_rate    <- parameter()  # Recovery rate from severe infection (Is)
cfr_normal              <- parameter()  # Case fatality rate for non-severe cases (I)
cfr_severe              <- parameter()  # Case fatality rate for severe cases (Is)
prop_complications      <- parameter()  # Proportion of severe recoveries leading to complications (Is → Rc)

# -- 4. TRANSMISSION AND CONTACT STRUCTURE --
R0               <- parameter()  # Basic reproduction number
tt_R0            <- parameter()  # Time points for changes in R0
no_R0_changes    <- parameter()  # Number of R0 change points
contact_matrix   <- parameter()  # Age-to-age contact matrix (n_age x n_age)
seeded           <- parameter()  # Initial seeding pattern (n_age x n_vacc x n_risk x no_seeded_changes)
tt_seeded        <- parameter()  # Time points for changes in seeding
no_seeded_changes <- parameter() # Number of seeding change points

# -- 5. VACCINATION --
tt_vaccination_coverage       <- parameter()  # Time points for changing vaccination
no_vacc_changes               <- parameter()  # Number of vaccination change events
vaccination_coverage          <- parameter()  # Coverage values over time (dim4 = no_vacc_changes)
age_vaccination_beta_modifier <- parameter()  # Age & vacc modifier to beta (reduces transmission)
stochastic_vaccination <- parameter(1)  # Whether vaccination is stochastic (1, so that whole people are vaccinated) or deterministic (0)

# -- 6. DEMOGRAPHY (BIRTHS AND DEATHS) --
crude_death        <- parameter()       # Crude death rate (n_age x n_risk x no_death_changes)
no_death_changes   <- parameter()       # Number of death rate change events
tt_death_changes   <- parameter()       # Time points for death rate changes
crude_birth        <- parameter()       # Crude birth rate (n_age x no_birth_changes)
no_birth_changes   <- parameter()       # Number of birth rate change events
tt_birth_changes   <- parameter()       # Time points for birth rate changes
repro_low          <- parameter()       # Lower age index for reproductive population
repro_high         <- parameter()       # Upper age index for reproductive population
repro_weight   <- parameter()   # Weighting of age-specific contributions to reproductive population
simp_birth_death   <- parameter(1)      # If 1, births match deaths to stabilize pop
stochastic_birth   <- parameter(0)      # If 1, births are drawn from a binomial
aging_rate <- parameter()               # Aging rate

# -- 7. MATERNAL PROTECTION --
age_maternal_protection_ends <- parameter()  # Age below which maternal protection applies
protection_weight_vacc       <- parameter()  # Proportion protected from vaccinated mothers
protection_weight_rec        <- parameter()  # Proportion protected from naturally immune mothers

# -- 8. MIGRATION --
no_migration_changes      <- parameter()  # Number of migration change points
tt_migration              <- parameter()  # Time points for migration changes
migration_in_number       <- parameter()  # Net migration per stratum (n_age x n_vacc x n_risk x time)
migration_distribution_values <- parameter()  # Relative weight of compartments (S, E, I, R, Is, Rc)

# -- 9. FITTING PARAMETERS --
reporting_rate <- parameter(1)        # Scalar to modify case seeding
R0_modifier    <- parameter(1)        # Scalar to modify R0
vaccination_modifier <- parameter(1)  # Scalar to modify vaccination

# -- 10. WANING PARAMETERS --
short_term_waning <- parameter()  # Rate from short-term → long-term protection (per age group and vacc group)
long_term_waning  <- parameter()  # Rate from long-term → unvaccinated (per age group and vacc group)


# ------------------------------------------------------------------------------
# CALCULATED PARAMETERS — Derived from user inputs or interpolated
# ------------------------------------------------------------------------------
# Compute all intermediate quantities used for transmission, demography, immunity, and vaccination dynamics.

# 1. POPULATION TOTALS

# Total population at current timestep
N <- sum(S) + sum(E) + sum(I) + sum_R + sum(Is) + sum(Rc)

# Population by age and risk group (used for background death and births)
Npop_age_risk[, ] <- sum(S[i, , j]) + sum(E[i, , j]) + sum(I[i, , j]) + sum(R[i, , j]) +
  sum(Is[i, , j]) + sum(Rc[i, , j])

# Population by age (used for force of infection and seropositivity)
Npop_age[] <- sum(S_available[i, , ]) + sum(E_available[i, , ]) + sum(I_available[i, , ]) +
  sum(R_available[i, , ]) + sum(Is_available[i, , ]) + sum(Rc_available[i, , ])

# 2. DEATH RATES

# Interpolate death rate changes over time
death_int <- interpolate(tt_death_changes, crude_death, "constant")

# Background death rate: fixed or time-varying
background_death[, ] <- if (simp_birth_death == 1)
  max(min(crude_death[i, j, 1], 1), 0) else
    max(min(death_int[i, j], 1), 0)

# Binomial draw for background deaths per age-risk group
Npop_background_death[, ] <- if (Npop_age_risk[i, j] <= 0) 0 else
  Binomial(Npop_age_risk[i, j], max(min(background_death[i, j], 1), 0))

# 3. BIRTHS

# Interpolate reproductive weight over time
repro_weight_now <- interpolate(tt_migration, repro_weight, "constant")

# Reproductive population (weighted sum across compartments)
# Here we only calculate the reproductive population if it is between repro_low and repro_high, and multiply this by the repro_weight. This value contains the proportion of the age group that is of reproductive age (15-50)
reproductive_population[] <- if (i >= repro_low && i <= repro_high)
  ((sum(S[i, , ]) + sum(E[i, , ]) + sum(I[i, , ]) +
           sum(R[i, , ]) + sum(Is[i, , ]) + sum(Rc[i, , ])) * repro_weight_now[i]) else 0

# Birth rate is based on current background death rate
birth_rate[] <- if (reproductive_population[i] <= 0) 0 else
  max(0, sum(Npop_background_death[i, ]) / max(reproductive_population[i], 1e-12))

# Interpolate time-varying crude birth rate
birth_int <- interpolate(tt_birth_changes, crude_birth, "constant")

# Compute births
# The stochastic_birth argument is 0 by default, and represents whether to use a constant rate, or to sample
Births[] <- if (reproductive_population[i] <= 0) 0 else if (simp_birth_death == 1)
  Binomial(reproductive_population[i], max(min(birth_rate[i] / 2, 1), 0)) else if (stochastic_birth == 1) Binomial(reproductive_population[i], max(min(birth_int[i] / 2, 1), 0)) else (reproductive_population[i] * max(min(birth_int[i] / 2, 1), 0))

# 4. MATERNAL IMMUNITY CONTRIBUTIONS

# Vaccinated mothers in reproductive age range: never infected (S or E) and in a vaccinated stratum (≥ 2),
# weighted by the share of the age group that is of reproductive age
vaccinated_mums[] <- if (n_vacc <= 1 || i < repro_low || i > repro_high) 0 else
  max(sum(S[i, 2:n_vacc, ]) +
        sum(E[i, 2:n_vacc, ]), 0) * repro_weight_now[i]

# Naturally immune mothers (infected now or in the past, whether or not vaccinated)
antibody_mums[] <- if (i < repro_low || i > repro_high) 0 else
  max(sum(I[i, , ]) +
        sum(R[i, , ]) +
        sum(Is[i, , ]) +
        sum(Rc[i, , ]), 0) * repro_weight_now[i]

# Proportion of newborns with maternal antibodies: mothers are anyone of reproductive age, so these are shares of
# the whole reproductive population (they were indexed by age group, and read at the infant age group, where they
# are always zero)
prop_maternal_vaccinated <- if (sum(reproductive_population) <= 0) 0 else max(min(sum(vaccinated_mums) / sum(reproductive_population), 1), 0)
prop_maternal_natural <- if (sum(reproductive_population) <= 0) 0 else max(min(sum(antibody_mums) / sum(reproductive_population), 1), 0)

# Reduction in susceptibility of infants (age groups up to age_maternal_protection_ends) from maternal antibodies
maternal_protection <- max(min(protection_weight_vacc * prop_maternal_vaccinated +
                                 protection_weight_rec * prop_maternal_natural, 1), 0)

# 5. VACCINATION COVERAGE

# Interpolated vaccination coverage (age-, vacc-, risk- specific)
vaccination_prop_intermediate <- interpolate(tt_vaccination_coverage, vaccination_coverage, "constant")
vaccination_prop[, , ] <- vaccination_prop_intermediate[i, j, k] * vaccination_modifier

# 6. TRANSMISSION PARAMETERS

# Effective infectious period, accounting for severity mix and mortality
infectious_period[, , ] <- if (
  (severe_recovery_rate + cfr_severe[i, j, k] + background_death[i, k]) <= 0 ||
  (recovery_rate + cfr_normal[i, j, k] + background_death[i, k]) <= 0
) 0 else
  (1 - prop_severe[i, j, k]) / (recovery_rate + cfr_normal[i, j, k] + background_death[i, k]) +
  prop_severe[i, j, k] / (severe_recovery_rate + cfr_severe[i, j, k] + background_death[i, k])

# Interpolated time-varying R0
t_R0 <- interpolate(tt_R0, R0, "constant")

# Base transmission rate
beta[, , ] <- if (infectious_period[i, j, k] <= 0) 0 else
  (R0_modifier * t_R0) / infectious_period[i, j, k]

# Adjusted beta (infectiousness) based on vaccination. Maternal protection reduces infants' susceptibility, so it is
# applied in the force of infection below, not here
beta_updated[, , ] <- beta[i, j, k] * (1 - age_vaccination_beta_modifier[i, j, k])

# 7. FORCE OF INFECTION

# Weighted sum of infectious individuals contributing to transmission
inf_weighted[, , ] <- beta_updated[i, j, k] * (I_available[i, j, k] + Is_available[i, j, k])
infectious_source[] <- sum(inf_weighted[i, , ])  # By age only

# Age-specific FOI: contact matrix × prevalence of (weighted) infection in the contacted age group
# contact_matrix[i, j] is the contacts a person in age group i makes with age group j (reciprocal, scaled to a dominant
# eigenvalue of 1 so that beta = R0 / infectious period; see contact_matrix_single_year()), so the chance a contact is
# infectious is the infectious share of age group j, not of age group i
lambda_contact[, ] <- if (Npop_age[j] <= 0) 0 else contact_matrix[i, j] * infectious_source[j] / Npop_age[j]

# Raw FOI per age group
lambda_raw[] <- sum(lambda_contact[i, ])

# Final FOI per age-vacc-risk stratum
lambda[, , ] <- if (N <= 0) 0 else if (i <= age_maternal_protection_ends)
  max(0, lambda_raw[i]) * (1 - age_vaccination_beta_modifier[i, j, k]) * (1 - maternal_protection) else
    max(0, lambda_raw[i]) * (1 - age_vaccination_beta_modifier[i, j, k])

# 8. Reff
# The effective reproduction number is not calculated here: it is the dominant eigenvalue of the next generation
# matrix, which odin cannot compute each step. Use effective_reproduction_number() (or summarise_immunity()) on the
# model state instead. The Reff output this replaced was the unweighted mean of the age groups' row sums, which is
# not a reproduction number, and was the most expensive calculation in the update.

# 9. SEEDING

# Interpolate seeding pattern over time
t_seeded <- interpolate(tt_seeded, seeded, "constant")

# Seeded infections S → E. The number seeded is the total over the seeding array; they are placed across ages and
# vaccination strata in proportion to the (effective) susceptibles left after today's infections and deaths, since
# an introduced infection can only land on someone susceptible. Placing them by population share, only in the
# unvaccinated stratum and capped at who was there, left many of them unplaced
seeds_total <- sum(t_seeded) * reporting_rate
S_left[, , ] <- max(S_available[i, j, k] - lambda_S[i, j, k] - S_death[i, j, k], 0)
seed_weight[, , ] <- S_left[i, j, k] * (1 - age_vaccination_beta_modifier[i, j, k])
seed_weight_total <- sum(seed_weight)
seeded_actual[, , ] <- if (seeds_total <= 0 || seed_weight[i, j, k] <= 0) 0 else
  min(Binomial(seeds_total, max(min(seed_weight[i, j, k] / seed_weight_total, 1), 0)), S_left[i, j, k])

# ------------------------------------------------------------------------------
# DIMENSIONS — Explicitly define array shapes for all variables
# ------------------------------------------------------------------------------

# -- 2. INITIAL POPULATION ARRAYS --
dim(S0)     <- c(n_age, n_vacc, n_risk)
dim(I0)     <- c(n_age, n_vacc, n_risk)
dim(Rpop0)  <- c(n_age, n_vacc, n_risk)

# -- 3. COMPARTMENT STATES (MAIN TRACKED STATES) --
dim(S)      <- c(n_age, n_vacc, n_risk)
dim(E)      <- c(n_age, n_vacc, n_risk)
dim(I)      <- c(n_age, n_vacc, n_risk)
dim(R)      <- c(n_age, n_vacc, n_risk)
dim(Is)     <- c(n_age, n_vacc, n_risk)
dim(Rc)     <- c(n_age, n_vacc, n_risk)

# -- 4. AGEING AND TRANSITION STATES --

dim(aging_rate) <- n_age

dim(S_after_aging)     <- c(n_age, n_vacc, n_risk)
dim(E_after_aging)     <- c(n_age, n_vacc, n_risk)
dim(I_after_aging)     <- c(n_age, n_vacc, n_risk)
dim(R_after_aging)     <- c(n_age, n_vacc, n_risk)
dim(Is_after_aging)    <- c(n_age, n_vacc, n_risk)
dim(Rc_after_aging)    <- c(n_age, n_vacc, n_risk)

dim(aging_into_S) <- c(n_age, n_vacc, n_risk)
dim(aging_out_of_S) <- c(n_age, n_vacc, n_risk)
dim(aging_into_E) <- c(n_age, n_vacc, n_risk)
dim(aging_out_of_E) <- c(n_age, n_vacc, n_risk)
dim(aging_into_I) <- c(n_age, n_vacc, n_risk)
dim(aging_out_of_I) <- c(n_age, n_vacc, n_risk)
dim(aging_into_R) <- c(n_age, n_vacc, n_risk)
dim(aging_out_of_R) <- c(n_age, n_vacc, n_risk)
dim(aging_into_Is) <- c(n_age, n_vacc, n_risk)
dim(aging_out_of_Is) <- c(n_age, n_vacc, n_risk)
dim(aging_into_Rc) <- c(n_age, n_vacc, n_risk)
dim(aging_out_of_Rc) <- c(n_age, n_vacc, n_risk)

dim(S_after_vaccination)  <- c(n_age, n_vacc, n_risk)
dim(E_after_vaccination)  <- c(n_age, n_vacc, n_risk)
dim(I_after_vaccination)  <- c(n_age, n_vacc, n_risk)
dim(R_after_vaccination)  <- c(n_age, n_vacc, n_risk)
dim(Is_after_vaccination) <- c(n_age, n_vacc, n_risk)
dim(Rc_after_vaccination) <- c(n_age, n_vacc, n_risk)

dim(S_after_waning)     <- c(n_age, n_vacc, n_risk)
dim(E_after_waning)     <- c(n_age, n_vacc, n_risk)
dim(I_after_waning)     <- c(n_age, n_vacc, n_risk)
dim(R_after_waning)     <- c(n_age, n_vacc, n_risk)
dim(Is_after_waning)    <- c(n_age, n_vacc, n_risk)
dim(Rc_after_waning)    <- c(n_age, n_vacc, n_risk)

# -- 5. VACCINATION TRANSITION ARRAYS --
dim(tt_vaccination_coverage) <- no_vacc_changes
dim(vaccination_coverage) <- c(n_age, n_vacc, n_risk, no_vacc_changes)
dim(vaccination_prop) <- c(n_age, n_vacc, n_risk)
dim(vaccination_prop_intermediate) <- c(n_age, n_vacc, n_risk)

dim(vaccinating_into_S)  <- c(n_age, n_vacc, n_risk)
dim(vaccinating_out_of_S) <- c(n_age, n_vacc, n_risk)
dim(vaccinating_into_E)  <- c(n_age, n_vacc, n_risk)
dim(vaccinating_out_of_E) <- c(n_age, n_vacc, n_risk)
dim(vaccinating_into_I)  <- c(n_age, n_vacc, n_risk)
dim(vaccinating_out_of_I) <- c(n_age, n_vacc, n_risk)
dim(vaccinating_into_R)  <- c(n_age, n_vacc, n_risk)
dim(vaccinating_out_of_R) <- c(n_age, n_vacc, n_risk)
dim(vaccinating_into_Is)  <- c(n_age, n_vacc, n_risk)
dim(vaccinating_out_of_Is) <- c(n_age, n_vacc, n_risk)
dim(vaccinating_into_Rc)  <- c(n_age, n_vacc, n_risk)
dim(vaccinating_out_of_Rc) <- c(n_age, n_vacc, n_risk)

# -- 6. WANING TRANSITIONS --
dim(waning_R) <- c(n_age, n_vacc, n_risk)
dim(waning_Rc) <- c(n_age, n_vacc, n_risk)

dim(waning_from_S_short) <- c(n_age, n_vacc, n_risk)
dim(waning_to_S_long) <- c(n_age, n_vacc, n_risk)
dim(waning_from_S_long) <- c(n_age, n_vacc, n_risk)
dim(waning_to_S_unvaccinated) <- c(n_age, n_vacc, n_risk)

dim(waning_from_E_short) <- c(n_age, n_vacc, n_risk)
dim(waning_to_E_long) <- c(n_age, n_vacc, n_risk)
dim(waning_from_E_long) <- c(n_age, n_vacc, n_risk)
dim(waning_to_E_unvaccinated) <- c(n_age, n_vacc, n_risk)

dim(waning_from_I_short) <- c(n_age, n_vacc, n_risk)
dim(waning_to_I_long) <- c(n_age, n_vacc, n_risk)
dim(waning_from_I_long) <- c(n_age, n_vacc, n_risk)
dim(waning_to_I_unvaccinated) <- c(n_age, n_vacc, n_risk)

dim(waning_from_R_short) <- c(n_age, n_vacc, n_risk)
dim(waning_to_R_long) <- c(n_age, n_vacc, n_risk)
dim(waning_from_R_long) <- c(n_age, n_vacc, n_risk)
dim(waning_to_R_unvaccinated) <- c(n_age, n_vacc, n_risk)

dim(waning_from_Is_short) <- c(n_age, n_vacc, n_risk)
dim(waning_to_Is_long) <- c(n_age, n_vacc, n_risk)
dim(waning_from_Is_long) <- c(n_age, n_vacc, n_risk)
dim(waning_to_Is_unvaccinated) <- c(n_age, n_vacc, n_risk)

dim(waning_from_Rc_short) <- c(n_age, n_vacc, n_risk)
dim(waning_to_Rc_long) <- c(n_age, n_vacc, n_risk)
dim(waning_from_Rc_long) <- c(n_age, n_vacc, n_risk)
dim(waning_to_Rc_unvaccinated) <- c(n_age, n_vacc, n_risk)

dim(short_term_waning) <- c(n_age, n_vacc)
dim(long_term_waning)  <- c(n_age, n_vacc)


# -- 7. MIGRATION VARIABLES --
dim(tt_migration)              <- no_migration_changes
dim(migration_distribution)    <- 6
dim(migration_distribution_values) <- c(6, no_migration_changes)
dim(migration_in_number)       <- c(n_age, n_vacc, n_risk, no_migration_changes)
dim(migration_adjusted)        <- c(n_age, n_vacc, n_risk)
dim(migration)                 <- c(n_age, n_vacc, n_risk)

dim(migration_S)   <- c(n_age, n_vacc, n_risk)
dim(migration_E)   <- c(n_age, n_vacc, n_risk)
dim(migration_I)   <- c(n_age, n_vacc, n_risk)
dim(migration_R)   <- c(n_age, n_vacc, n_risk)
dim(migration_Is)  <- c(n_age, n_vacc, n_risk)
dim(migration_Rc)  <- c(n_age, n_vacc, n_risk)

# -- 8. BIRTH & DEATH CALCULATIONS --
dim(Births)                 <- n_age
dim(reproductive_population) <- n_age
dim(birth_rate)            <- n_risk
dim(crude_birth)           <- c(n_age, no_birth_changes)
dim(crude_death)           <- c(n_age, n_risk, no_death_changes)
dim(tt_birth_changes)      <- no_birth_changes
dim(tt_death_changes)      <- no_death_changes
dim(background_death)      <- c(n_age, n_risk)
dim(Npop_background_death) <- c(n_age, n_risk)
dim(birth_int)             <- n_age
dim(death_int)             <- c(n_age, n_risk)

dim(S_death)  <- c(n_age, n_vacc, n_risk)
dim(E_death)  <- c(n_age, n_vacc, n_risk)
dim(I_death)  <- c(n_age, n_vacc, n_risk)
dim(R_death)  <- c(n_age, n_vacc, n_risk)
dim(Is_death) <- c(n_age, n_vacc, n_risk)
dim(Rc_death) <- c(n_age, n_vacc, n_risk)

# -- 9. TRANSMISSION CALCULATIONS --
dim(inf_weighted)     <- c(n_age, n_vacc, n_risk)
dim(infectious_source) <- n_age
dim(lambda_contact)   <- c(n_age, n_age)
dim(lambda_raw)       <- n_age
dim(lambda_S) <- c(n_age, n_vacc, n_risk)
dim(beta_updated) <- c(n_age, n_vacc, n_risk)
dim(lambda) <- c(n_age, n_vacc, n_risk)
dim(infectious_period) <- c(n_age, n_vacc, n_risk)
dim(beta) <- c(n_age, n_vacc, n_risk)
dim(tt_R0) <- no_R0_changes
dim(R0) <- no_R0_changes
dim(cfr_normal) <- c(n_age, n_vacc, n_risk)
dim(cfr_severe) <- c(n_age, n_vacc, n_risk)
dim(prop_severe) <- c(n_age, n_vacc, n_risk)
dim(prop_complications) <- c(n_age, n_vacc, n_risk)
dim(age_vaccination_beta_modifier) <- c(n_age, n_vacc, n_risk)
dim(contact_matrix) <- c(n_age, n_age)

# -- 10. SEEDING & FITTING OUTPUTS --
dim(seeded_actual)    <- c(n_age, n_vacc, n_risk)
dim(S_left)           <- c(n_age, n_vacc, n_risk)
dim(seed_weight)      <- c(n_age, n_vacc, n_risk)
dim(seropositive)     <- n_age
dim(serosurvey)       <- n_age
dim(incubated) <- c(n_age, n_vacc, n_risk)
dim(recovered_I_to_R) <- c(n_age, n_vacc, n_risk)
dim(recovered_from_Is) <- c(n_age, n_vacc, n_risk)
dim(into_I) <- c(n_age, n_vacc, n_risk)
dim(into_Is) <- c(n_age, n_vacc, n_risk)
dim(recovered_Is_to_R) <- c(n_age, n_vacc, n_risk)
dim(recovered_Is_to_Rc) <- c(n_age, n_vacc, n_risk)
dim(Npop_age_risk) <- c(n_age, n_risk)
dim(tt_seeded) <- no_seeded_changes
dim(seeded) <- c(n_age, n_vacc, n_risk, no_seeded_changes)
dim(t_seeded) <- c(n_age, n_vacc, n_risk)

# -- 11. REPRODUCTIVE AGE STRUCTURE --
dim(repro_weight)     <- c(n_age, no_migration_changes)
dim(repro_weight_now) <- n_age
dim(vaccinated_mums) <- n_age
dim(antibody_mums) <- n_age

# -- 12. TRANSITION POOLS FOR DERIVED COMPARTMENTS --
dim(S_available)   <- c(n_age, n_vacc, n_risk)
dim(E_available)   <- c(n_age, n_vacc, n_risk)
dim(I_available)   <- c(n_age, n_vacc, n_risk)
dim(R_available)   <- c(n_age, n_vacc, n_risk)
dim(Is_available)  <- c(n_age, n_vacc, n_risk)
dim(Rc_available)  <- c(n_age, n_vacc, n_risk)

dim(Npop_age) <- n_age

# ------------------------------------------------------------------------------
# ADDITIONAL OUTPUTS — For diagnostics, summaries, and sanity checks
# ------------------------------------------------------------------------------

# ------------------------------------------------------------------------------
# 1. TOTAL POPULATION TRACKING
# ------------------------------------------------------------------------------

# Current total population (recalculated at each step)
update(total_pop) <- N
# Initial total population (from starting state)
initial(total_pop) <- sum(S0) + sum(I0) + sum(Rpop0)

# ------------------------------------------------------------------------------
# 2. SEROLOGICAL OUTPUT
# ------------------------------------------------------------------------------

# Age-specific proportion seropositive (excluding unvaccinated)
update(seropositive[]) <- if(Npop_age[i] <= 0) 0 else (
  sum(S[i, 2:n_vacc, ]) +
    sum(I[i, , ]) +
    sum(Is[i, , ]) +
    sum(R[i, , ]) +
    sum(Rc[i, , ])
) / Npop_age[i]

initial(seropositive[]) <- 0

# ------------------------------------------------------------------------------
# 3. BIRTHS AND DEATHS
# ------------------------------------------------------------------------------

update(total_births) <- sum(Births)
initial(total_births) <- 0

update(total_deaths) <- sum(S_death) + sum(E_death) + sum(I_death) +
  sum(R_death) + sum(Is_death) + sum(Rc_death)
initial(total_deaths) <- 0

# ------------------------------------------------------------------------------
# 4. CASES
# ------------------------------------------------------------------------------

# -- New infections (used for output) --
# Seeded infections pass through E, so they are counted here when they become infectious
update(new_case[, , ]) <- incubated[i, j, k]
initial(new_case[, , ]) <- I0[i, j, k]
dim(new_case) <- c(n_age, n_vacc, n_risk)

# ------------------------------------------------------------------------------
# 5. DEBUGGING
# ------------------------------------------------------------------------------
# When enabled this allows debugging.
# browser(phase = "update")
