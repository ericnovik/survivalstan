test_that("stan_surv returns expected error until implemented", {
  expect_error(
    stan_surv(Surv(1, 1) ~ 1, data = data.frame(x = 1)),
    "stan_surv\\(\\) is not yet implemented"
  )
})
