#' Bayesian survival models via Stan
#'
#' Bayesian inference for survival (time-to-event) models. Fits flexible parametric
#' and spline-based survival models with proportional or non-proportional hazards.
#' Uses [cmdstanr](https://mc-stan.org/cmdstanr/) for compilation and sampling.
#'
#' @param formula A two-sided formula with a `Surv()` object on the left-hand side.
#' @param data A data frame containing the variables in the formula.
#' @param basehaz Baseline hazard specification (default: `"ms"`).
#' @param ... Additional arguments (placeholder for Phase 2 implementation).
#'
#' @return A `survstanfit` object (placeholder until Phase 3).
#'
#' @import cmdstanr
#' @importFrom survival Surv
#' @export
#' @examples
#' \donttest{
#' # Placeholder - full implementation in Phase 2-3
#' # m <- stan_surv(Surv(time, status) ~ x, data = mydata)
#' }
stan_surv <- function(formula, data, basehaz = "ms", ...) {
  if (!requireNamespace("cmdstanr", quietly = TRUE)) {
    stop("The 'cmdstanr' package is required. Install with install.packages(\"cmdstanr\").",
         call. = FALSE)
  }
  if (!inherits(formula, "formula")) {
    stop("'formula' must be a formula object.")
  }
  if (!inherits(data, "data.frame")) {
    stop("'data' must be a data frame.")
  }
  stop("stan_surv() is not yet implemented. See MIGRATION_PLAN.md for phases.")
}
