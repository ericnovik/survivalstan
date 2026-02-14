// survivalstan: Bayesian survival models
// Placeholder - full Stan code to be migrated in Phase 2
// Source: rstanarm feature/survival branch

functions {
  // Functions block - to be populated from rstanarm surv.stan
}

data {
  // Data block - to be populated from rstanarm surv.stan
  int<lower=0> N;  // placeholder
}

parameters {
  // Parameters block - to be populated from rstanarm surv.stan
  real intercept;
}

model {
  // Model block - to be populated from rstanarm surv.stan
  intercept ~ normal(0, 20);
}
