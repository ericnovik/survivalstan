pkgname <- "survivalstan"
source(file.path(R.home("share"), "R", "examples-header.R"))
options(warn = 1)
library('survivalstan')

base::assign(".oldSearch", base::search(), pos = 'CheckExEnv')
base::assign(".old_wd", base::getwd(), pos = 'CheckExEnv')
cleanEx()
nameEx("stan_surv")
### * stan_surv

flush(stderr()); flush(stdout())

### Name: stan_surv
### Title: Bayesian survival models via Stan
### Aliases: stan_surv

### ** Examples




### * <FOOTER>
###
cleanEx()
options(digits = 7L)
base::cat("Time elapsed: ", proc.time() - base::get("ptime", pos = 'CheckExEnv'),"\n")
grDevices::dev.off()
###
### Local variables: ***
### mode: outline-minor ***
### outline-regexp: "\\(> \\)?### [*]+" ***
### End: ***
quit('no')
