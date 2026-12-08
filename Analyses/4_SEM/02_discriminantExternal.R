# =============================================================================
# 02_discriminantExternal.R
#
# Study 4 (N = 579, SAI descriptive): discriminant validity of the six ESTA
# factors against the neighbouring constructs of the integrative SAI model
# (acceptability, perceived risk, perceived benefit, negative and positive
# affect, institutional trust) and against trust in actors of SAI research and
# deployment (Mercer et al. items, not used in the SEM).
# Reviewer 1, point R1-09; Reviewer 2, point R2-03.
#
# Measurement model = the measurement part of output/SEM_ESTA.inp (same items,
# same residual covariances), with all factors freely correlated and the six
# ESTA factors as first-order factors. Estimated with lavaan (MLR, FIML),
# because Mplus is not required to run this script.
#
# Note: Study 4 contains no measure of perceived social norms, so relativism
# cannot be tested against social norms with these data.
#
# Run from the repository root:
#   Rscript "Analyses/4_SEM/02_discriminantExternal.R"
# =============================================================================

suppressPackageStartupMessages({
  library(readxl)
  library(lavaan)
  library(semTools)
})

base    <- "Analyses/4_SEM"
out_dir <- file.path(base, "output_discriminantExternal")
dir.create(out_dir, showWarnings = FALSE)
set.seed(20261208)

# ---- data -------------------------------------------------------------------
x <- suppressMessages(read_excel(file.path(base, "data/questionnaire.xlsx")))
stopifnot(nrow(x) == 579)

# map Mplus variable names (output/SEM_ESTA.inp) to questionnaire.xlsx columns
mplus_to_xlsx <- function(v) {
  if (grepl("^(bi|bir|gen|genr|genOwn|genOwnr)\\d+$", v))
    return(paste0("acceptability-", sub("^[a-zA-Z]+(\\d+)$", "\\1", v), sub("\\d+$", "", v)))
  if (grepl("^[br]\\d+$", v)) return(paste0("RiskBenefit-", sub("^([br])(\\d+)$", "\\2\\1", v)))
  if (grepl("^[np]\\d+$", v)) return(paste0("panas-", sub("^([np])(\\d+)$", "\\2\\1", v)))
  if (grepl("^trust\\d+m?$", v)) return(sub("^trust", "trust-", v))
  v
}
inp <- readLines(file.path(base, "output/SEM_ESTA.inp"))
a <- grep("NAMES ARE", inp); b <- grep("^\\s*;", inp); b <- b[b > a][1]
mplus_names <- scan(text = paste(inp[(a + 1):(b - 1)], collapse = " "), what = "", quiet = TRUE)
extra <- c("trust08m", "trust09m", "trust10m", "trust11m")   # Mercer et al. items
vars <- c(mplus_names, extra)
dat <- as.data.frame(lapply(setNames(vars, vars), function(v) as.numeric(x[[mplus_to_xlsx(v)]])))

# assertion: identical to the Mplus data file used for the published SEM
mdat <- read.table(file.path(base, "output/ESTA_SEM.dat"), na.strings = ".", col.names = mplus_names)
stopifnot(all(vapply(mplus_names, function(v) isTRUE(all.equal(dat[[v]], mdat[[v]])), TRUE)))

# ---- measurement model (from SEM_ESTA.inp) ----------------------------------
esta <- '
  Hedo =~ hedonism01 + hedonism04 + hedonism05 + hedonism06 + hedonism07 + hedonism08
  Util =~ utilitarian01 + utilitarian02 + utilitarian03 + utilitarian04 + utilitarian05 +
          utilitarian06 + utilitarian07 + utilitarian08 + utilitarian09
  Cont =~ contractualist01 + contractualist02 + contractualist03 + contractualist04 +
          contractualist05 + contractualist06
  Deon =~ deontology02 + deontology03 + deontology04 + deontology05 + deontology06 + deontology08
  Virt =~ virtue01 + virtue02 + virtue03 + virtue04 + virtue05 + virtue08 + virtue09
  Rela =~ relativist01 + relativist02 + relativist03 + relativist04 + relativist05
'
neigh <- '
  Accept =~ bi01 + gen01 + bi02 + genr02 + bir03 + gen03 + bir04 + genr04 + bi05 + gen05 +
            bir06 + bi07 + bir08 + bi09
  Risk   =~ r01 + r02 + r03 + r04 + r05
  Benf   =~ b01 + b02 + b03 + b04 + b05
  negEmo =~ n01 + n02 + n03 + n04 + n05 + n06 + n07 + n08 + n09 + n10
  posEmo =~ p01 + p02 + p03 + p04 + p05 + p07 + p08 + p09 + p10
  Trust  =~ trust01 + trust02 + trust03 + trust04 + trust05 + trust06 + trust07
  b02 ~~ b03
  n03 ~~ n07
  n05 ~~ n06
  n04 ~~ n10
  p01 ~~ p09
  p09 ~~ p10
  p03 ~~ p10
  trust02 ~~ trust03
  trust04 ~~ trust05
  trust06 ~~ trust07
'
trust_sai <- '  TrustSAI =~ trust08m + trust09m + trust10m + trust11m\n'

esta_f  <- c("Hedo", "Util", "Cont", "Deon", "Virt", "Rela")
neigh_f <- c("Accept", "Risk", "Benf", "negEmo", "posEmo", "Trust")

fit_cfa <- function(model) cfa(model, data = dat, estimator = "MLR", missing = "fiml", std.lv = TRUE)

# TrustSAI is kept only if it converges and all standardized loadings are >= .40
fit_try <- fit_cfa(paste(esta, neigh, trust_sai))
ld <- subset(standardizedSolution(fit_try), op == "=~" & lhs == "TrustSAI")
keep_trust_sai <- lavInspect(fit_try, "converged") && all(ld$est.std >= .40)
cat("TrustSAI loadings:", round(ld$est.std, 2), "-> kept:", keep_trust_sai, "\n")
if (keep_trust_sai) neigh_f <- c(neigh_f, "TrustSAI")
model <- paste(esta, neigh, if (keep_trust_sai) trust_sai)
fit   <- if (keep_trust_sai) fit_try else fit_cfa(model)
stopifnot(lavInspect(fit, "converged"))
stopifnot(min(eigen(lavInspect(fit, "cov.lv"))$values) > 0)   # admissible solution

fm <- fitMeasures(fit, c("chisq.scaled", "df.scaled", "cfi.robust", "tli.robust",
                         "rmsea.robust", "srmr"))
print(round(fm, 3))
write.csv(data.frame(index = names(fm), value = unname(fm)),
          file.path(out_dir, "fit_measurement_model.csv"), row.names = FALSE)

# ---- 1. latent correlations with 95% CI ------------------------------------
ss <- standardizedSolution(fit)
lc <- subset(ss, op == "~~" & ((lhs %in% esta_f & rhs %in% neigh_f) | (rhs %in% esta_f & lhs %in% neigh_f)))
lc$esta  <- ifelse(lc$lhs %in% esta_f, lc$lhs, lc$rhs)
lc$neigh <- ifelse(lc$lhs %in% esta_f, lc$rhs, lc$lhs)
lat <- data.frame(esta = lc$esta, neighbour = lc$neigh, r = lc$est.std,
                  ci_lower = lc$ci.lower, ci_upper = lc$ci.upper, row.names = NULL)
stopifnot(nrow(lat) == length(esta_f) * length(neigh_f))

# Virtue ethics with the single item "university researchers studying SAI"
# (observed item; correlation attenuated by the item's measurement error)
fit_item <- fit_cfa(paste(esta, "  Virt ~~ trust10m\n  trust10m ~~ trust10m\n"))
ssi <- subset(standardizedSolution(fit_item), op == "~~" & lhs == "Virt" & rhs == "trust10m")
lat <- rbind(lat, data.frame(esta = "Virt", neighbour = "trust10m_university_researchers (single item)",
                             r = ssi$est.std, ci_lower = ssi$ci.lower, ci_upper = ssi$ci.upper))
write.csv(lat, file.path(out_dir, "latent_cor_ESTA_neighbours.csv"), row.names = FALSE)

# ---- 2. HTMT2 with bootstrap CI ---------------------------------------------
# bootstrap logic adapted from Analyses/3_factor_IRT_Analyses/discriminant_validity_analysis.R
# (bootstrap_htmt_ci); HTMT is computed without the residual covariances.
htmt_model <- paste(esta, gsub("\n\\s*[a-z0-9]+ ~~ [a-z0-9]+", "", neigh), if (keep_trust_sai) trust_sai)
htmt_pairs <- function(d) {
  m <- htmt(htmt_model, data = d, htmt2 = TRUE, absolute = TRUE)
  sapply(seq_len(nrow(lat) - 1), function(k) m[lat$esta[k], lat$neighbour[k]])
}
point <- htmt_pairs(dat)
R <- 1000
boot <- replicate(R, htmt_pairs(dat[sample(nrow(dat), replace = TRUE), , drop = FALSE]))
ht <- data.frame(esta = lat$esta[-nrow(lat)], neighbour = lat$neighbour[-nrow(lat)],
                 htmt2 = point,
                 ci_lower = apply(boot, 1, quantile, .025, na.rm = TRUE),
                 ci_upper = apply(boot, 1, quantile, .975, na.rm = TRUE))
write.csv(ht, file.path(out_dir, "htmt2_ESTA_neighbours.csv"), row.names = FALSE)

# ---- 3. targeted tests: r fixed to 1 and to .85 (Ronkko & Cho, 2022) -------
lat_lat <- lat[-nrow(lat), ]
top <- lat_lat[which.max(abs(lat_lat$r)), ]
pairs <- unique(rbind(
  data.frame(esta = "Virt", neighbour = "Trust"),
  if (keep_trust_sai) data.frame(esta = "Virt", neighbour = "TrustSAI"),
  data.frame(esta = top$esta, neighbour = top$neighbour)
))
test_pair <- function(f1, f2, value) {
  sgn <- sign(lat_lat$r[lat_lat$esta == f1 & lat_lat$neighbour == f2])
  fit_c <- fit_cfa(paste(model, sprintf("  %s ~~ %s*%s\n", f1, sgn * value, f2)))
  lrt <- lavTestLRT(fit, fit_c, method = "satorra.bentler.2010")
  data.frame(esta = f1, neighbour = f2, fixed_r = sgn * value,
             delta_chisq = lrt[2, "Chisq diff"], delta_df = lrt[2, "Df diff"],
             p = lrt[2, "Pr(>Chisq)"])
}
# Only the .85 cut-off is tested: models with r fixed to 1 are inadmissible here
# (non-positive-definite latent covariance matrix, negative scaled chi-square
# differences), and rejecting r = .85 implies rejecting r = 1.
tests <- do.call(rbind, lapply(seq_len(nrow(pairs)), function(i)
  test_pair(pairs$esta[i], pairs$neighbour[i], .85)))
tests <- merge(tests, lat_lat, by = c("esta", "neighbour"))
tests$ci_upper_below_.85 <- abs(ifelse(tests$r > 0, tests$ci_upper, tests$ci_lower)) < .85
write.csv(tests, file.path(out_dir, "targeted_tests.csv"), row.names = FALSE)

print(lat, digits = 2); print(ht, digits = 2); print(tests, digits = 3)
cat("\nmax |r| =", round(max(abs(lat_lat$r)), 3), "; max HTMT2 =", round(max(ht$htmt2), 3), "\n")
writeLines(capture.output(sessionInfo()), file.path(out_dir, "session_info.txt"))
