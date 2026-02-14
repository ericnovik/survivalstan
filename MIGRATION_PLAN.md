# Survivalstan Migration Plan

## Executive Summary

This document outlines a plan to extract survival analysis functionality from rstanarm into a standalone R package called **survivalstan**. The new package will use **cmdstanr** (instead of rstan) for Stan model compilation and sampling, support modern Stan syntax, and have no dependency on rstanarm.

---

## 1. Source Overview

### 1.1 rstanarm feature/survival Branch

**Primary source**: [stan-dev/rstanarm @ feature/survival](https://github.com/stan-dev/rstanarm/tree/feature/survival)

| Component | Location | Description |
|-----------|----------|-------------|
| Main modeling function | `R/stan_surv.R` | Core `stan_surv()` function (~1,800 lines) |
| Stan survival model | `src/stan_files/surv.stan` | ~49KB main survival model |
| Stan modular includes | `src/stan_files/{data,model,functions,tdata,tparameters,pre,gqs,parameters}/` | Survival-specific blocks |
| Data construction | `R/data_block.R` | Survival data block generation |
| Posterior methods | `R/posterior_survfit.R` | Survival curve predictions |
| Posterior methods | `R/posterior_predict.R` | Event time predictions (survival parts) |
| Log-likelihood | `R/log_lik.R` | Survival model log_lik (stanreg method) |
| Plotting | `R/plots.R` | Survival-specific plot methods |
| PP check | `R/pp_check.R`, `pp_data.R`, `pp_validate.R` | Posterior predictive checks |
| Misc utilities | `R/misc.R` | Shared utilities (subset for survival) |

### 1.2 rstanarm survival-rstantools Branch

**Secondary source**: [stan-dev/rstanarm @ survival-rstantools](https://github.com/stan-dev/rstanarm/tree/survival-rstantools)

- Merges `feature/survival` with rstantools/rstan 2.36+ compatibility
- Uses `configure`/`configure.win` (rstantools-style) instead of `configure.ac`
- rstan 2.36+ compatibility fixes from Andrew Johnson (March 2025)
- **Note**: Still uses rstan, not cmdstanr

---

## 2. Target Architecture

### 2.1 Package Structure (cmdstanr-based)

```
survivalstan/
├── DESCRIPTION           # cmdstanr, posterior, bayesplot; NOT rstanarm, rstan
├── NAMESPACE
├── R/
│   ├── stan_surv.R       # Main modeling function (adapted)
│   ├── formula.R          # parse_formula_and_data, tve(), Surv parsing
│   ├── data_prep.R        # make_model_frame, make_t, make_d, basis terms
│   ├── data_block.R       # Stan data list construction
│   ├── basehaz.R          # handle_basehaz_surv, make_basis, check_for_closed_form
│   ├── quadrature.R       # get_quadpoints, unstandardise_qpts
│   ├── fit_cmdstanr.R     # Wrapper to compile & run via cmdstanr
│   ├── survstanfit.R      # S3 class (replaces stanreg for survival)
│   ├── methods/           # summary, print, fixef, VarCorr, etc.
│   ├── posterior_*.R      # posterior_predict, posterior_survfit, posterior_linpred
│   ├── log_lik.R
│   ├── loo.R              # Optional: loo, kfold
│   ├── plots.R            # plot.survstanfit
│   ├── pp_check.R
│   └── utils.R            # Internal helpers (aa, uapply, stop2, etc.)
├── inst/
│   └── stan/
│       └── surv.stan      # Combined/standalone survival Stan program
├── man/
├── tests/
├── vignettes/
└── data/                  # bcancer, mice, frail if included
```

### 2.2 Key Design Decisions

| Decision | Choice | Rationale |
|----------|--------|------------|
| Stan backend | **cmdstanr** | Modern, no Rcpp/compiler at install; uses CmdStan |
| Object class | **survstanfit** (or similar) | Clean break from stanreg; can implement S3 methods for posterior, bayesplot |
| Stan program layout | **Single self-contained `surv.stan`** in `inst/stan/` | cmdstanr convention; include all needed blocks |
| Pre-compilation | **Compile at first `stan_surv()` call** | cmdstanr model; no pre-compiled binaries in package |
| rstantools | **Optional for structure** | `rstantools::rstan_create_package(..., use_cmdstanr = TRUE)` if available; else manual setup |

---

## 3. Migration Phases

### Phase 1: Package Scaffolding (Week 1)

**Goals**: Create minimal R package structure with cmdstanr and no rstanarm dependency.

1. **Initialize package**
   - Use `usethis::create_package()` or `rstantools::rstan_create_package(..., use_cmdstanr = TRUE)` if supported
   - Or manually: `DESCRIPTION`, `NAMESPACE`, `R/`, `inst/stan/`, `man/`, `tests/`

2. **DESCRIPTION dependencies**
   ```
   Imports:
     cmdstanr (>= 0.6.0),
     posterior (>= 1.4.0),
     stats,
     survival,
     splines,
     splines2,
     lme4 (for formula parsing / model frames),
     Matrix
   Suggests:
     bayesplot,
     loo,
     simsurv,
     testthat
   ```

3. **License**: Keep GPL-3 (compatible with rstanarm code reuse).

---

### Phase 2: Stan Code Migration and Modernization (Weeks 2–3)

**Goals**: Extract and update Stan code to modern Stan; produce a single compilable program.

1. **Extract survival-only Stan**
   - Copy `surv.stan` and all `#include`d files it uses.
   - Trace includes:
     - `surv.stan` → `data/NKX.stan`, `data/data_event.stan`, `data/hyperparameters_event.stan`, `data/glmer_stuff.stan`, `data/glmer_stuff2.stan`, `data/hyperparameters.stan`, `data/weights_offset.stan`
     - `model/event_lp.stan`, `model/make_eta.stan`, `model/make_eta_tmp.stan`, `model/make_eta_tmp2.stan`, `model/make_eta_z.stan`, `model/eta_*.stan`
     - `functions/`, `pre/`, `parameters/`, `tdata/`, `tparameters/`, `gqs/`

2. **Combine into one `inst/stan/surv.stan`**
   - Inline or `#include` all blocks into a single file (or minimal set) so cmdstanr can compile it.
   - Use relative `#include` paths if multiple files are kept.

3. **Stan language updates**
   - Replace deprecated syntax (e.g. `get_lp()` → `target +=` or direct use).
   - Update `reject()`/`print()` if used; Stan 2.x changes.
   - Check: `integrate_1d`, `ode_*`, `algebra_solver` signatures.
   - Run `stanc3`/CmdStan to confirm no deprecation warnings.

4. **Verification**
   - Compile with `cmdstanr::cmdstan_model()` on a minimal dataset.
   - Run short chains; compare key parameters to rstanarm `stan_surv` fit on same data.

---

### Phase 3: R Code Extraction and Refactoring (Weeks 4–6)

**Goals**: Implement `stan_surv()` and supporting R code without rstanarm.

1. **Core modeling (`R/stan_surv.R`)**
   - Copy from `feature/survival` and adapt:
     - Replace `stan()` / `rstan::sampling()` with `cmdstanr` workflow:
       - `cmdstanr::write_stan_tempfile()` or ship `inst/stan/surv.stan`
       - `mod$sample(data = standata, ...)`
       - Convert `$draws()` to format compatible with posterior/bayesplot
     - Remove rstanarm-specific args (e.g. some `algorithm` options if not supported).
     - Keep formula parsing, `basehaz`, `basehaz_ops`, `qnodes`, priors, `adapt_delta`, etc.

2. **Formula and data prep**
   - Extract from rstanarm:
     - `parse_formula_and_data` (Surv + tve + random effects)
     - `make_model_frame`, `make_t`, `make_d`
     - `handle_basehaz_surv`, `make_basis`, `check_for_closed_form`
     - `get_quadpoints`, `unstandardise_qpts`, `unstandardise_qwts`
   - Minimize or replace lme4 dependency (only for `model.matrix`/`model.frame` if needed).
   - Ensure `tve()` and Surv parsing work; add `tve` helper in `R/formula.R`.

3. **Stan data construction**
   - Port `mk_surv_data_block()` and related logic from `data_block.R`.
   - Output a single list matching the `data` block in `surv.stan`.

4. **New fit object (`survstanfit`)**
   - Store:
     - `$stanfit` or equivalent (e.g. `CmdStanMCMC` or draws array)
     - `$call`, `$formula`, `$data`, `$stan_data`
     - `$basehaz`, `$has_tve`, `$has_quadrature`
     - Parameter names, dims
   - Implement: `print`, `summary`, `fixef`, `ranef`, `VarCorr`, `coef`, `se`.

5. **Posterior methods**
   - `posterior_predict.survstanfit` (event times)
   - `posterior_survfit.survstanfit` (survival curves)
   - `posterior_linpred.survstanfit`
   - Return `posterior::draws_array` or compatible format for bayesplot/loo.

6. **Log-likelihood**
   - `log_lik.survstanfit`: extract from `log_lik.R`; use draws if `log_lik` not in Stan output.
   - Optional: add `log_lik` to Stan `generated quantities` for exact LOO.

7. **Plotting**
   - `plot.survstanfit`: baseline hazard, time-varying effects, survival curves.
   - Use bayesplot where applicable (e.g. `pp_check`).

8. **PP check**
   - Port `pp_check.survstanfit`, `pp_data` for survival (e.g. overlay observed vs predicted survival).

---

### Phase 4: Dependencies and Utilities (Week 7)

1. **Replace rstanarm internals**
   - `stop2`, `warning2`, `aa`, `uapply`, `rep_rows`, `keep_rows`, `get_idx_array`
   - `has_intercept`, `ai`, etc.
   - Implement locally in `R/utils.R` or small helper files.

2. **Prior helpers**
   - rstanarm uses `normal()`, `student_t()`, `exponential()`, `dirichlet()`, `decov()`.
   - Either:
     - Copy prior-construction helpers from rstanarm (GPL-3), or
     - Implement minimal versions that produce the same Stan data structures.

3. **Documentation**
   - roxygen2 for all exported functions.
   - Vignette: “Getting started with survivalstan”.
   - Update/copy “stan_surv: Survival Models” content from rstanarm.

---

### Phase 5: Testing and Validation (Weeks 8–9)

1. **Unit tests**
   - Formula parsing, `tve()`, Surv types (right, left, interval, delayed entry).
   - Stan data construction.
   - Prior helpers.
   - `posterior_predict`, `posterior_survfit` (dimensions, no NA).

2. **Integration tests**
   - Fit `stan_surv` on `bcancer`, `mice`, `frail` (or simsurv data).
   - Compare estimates to rstanarm `stan_surv` on same data (within Monte Carlo error).
   - Test all `basehaz` options: ms, bs, exp, weibull, gompertz, exp-aft, weibull-aft.

3. **CI**
   - GitHub Actions: R CMD check, testthat.
   - Optional: cmdstanr install and Stan compile step.

---

### Phase 6: Optional Extensions (Future)

- `loo.survstanfit`, `kfold` for model comparison.
- `prior_summary`, `posterior_interval`.
- Compatibility with `bayesplot` (e.g. `pp_check` with overlay).
- Consider including `jm.stan` (joint models) in a later release if scope expands.

---

## 4. Stan Code Dependency Map (surv.stan)

Extract from rstanarm’s `surv.stan` and includes:

```
surv.stan
├── data/
│   ├── NKX.stan
│   ├── data_event.stan
│   ├── hyperparameters_event.stan
│   ├── glmer_stuff.stan
│   ├── glmer_stuff2.stan
│   ├── hyperparameters.stan
│   └── weights_offset.stan
├── model/
│   ├── event_lp.stan
│   ├── make_eta.stan
│   ├── make_eta_tmp.stan
│   ├── make_eta_tmp2.stan
│   ├── make_eta_z.stan
│   └── eta_*.stan
├── functions/    (survival-specific)
├── pre/          (if used)
├── parameters/   (if used)
├── tdata/
├── tparameters/
└── gqs/          (for generated quantities)
```

Action: Create one combined `inst/stan/surv.stan` or a small set of files with relative `#include` so `cmdstanr` can compile.

---

## 5. Risk Mitigation

| Risk | Mitigation |
|------|------------|
| Stan deprecations break compilation | Test with recent CmdStan; fix syntax iteratively |
| rstanarm code tightly coupled | Copy only survival paths; stub non-survival branches |
| lme4 dependency for formulas | Use `stats::model.frame` + custom parsing for `tve`/random effects; or keep lme4 for `model.matrix` only |
| Performance vs rstanarm | cmdstanr typically on par or better; profile if needed |
| CRAN policy (no compilation in examples) | Use `\donttest` for `stan_surv()` examples; unit tests on cached fits or mock objects |

---

## 6. Checklist Summary

- [ ] Create survivalstan package scaffold (cmdstanr-based)
- [ ] Extract and combine Stan survival code into `inst/stan/surv.stan`
- [ ] Update Stan code for current Stan language
- [ ] Implement `stan_surv()` with cmdstanr
- [ ] Define `survstanfit` class and core methods
- [ ] Port `posterior_predict`, `posterior_survfit`, `log_lik`
- [ ] Port `plot`, `pp_check`
- [ ] Replace rstanarm internal utilities
- [ ] Add unit and integration tests
- [ ] Add vignette and documentation
- [ ] Validate against rstanarm on shared datasets

---

## 7. References

- [rstanarm feature/survival](https://github.com/stan-dev/rstanarm/tree/feature/survival)
- [rstanarm survival-rstantools](https://github.com/stan-dev/rstanarm/tree/survival-rstantools)
- [rstantools developer guidelines](https://stan-dev.r-universe.dev/rstantools/doc/developer-guidelines.Rmd)
- [cmdstanr documentation](https://mc-stan.org/cmdstanr/)
- [Stan User’s Guide](https://mc-stan.org/docs/stan-users-guide/)
