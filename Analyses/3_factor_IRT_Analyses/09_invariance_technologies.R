# =============================================================================
# 09_invariance_technologies.R
#
# Reviewer 1, point R1-07: measurement invariance of the final 39-item ESTA
#   (a) across the three Study 3 technologies (same participants: within-
#       subjects / longitudinal invariance), and
#   (b) across the two SAI scenario formats: Study 3 narrative (N = 297)
#       versus Study 4 descriptive (N = 579), independent samples
#       (multi-group CFA). Format and sample are confounded in (b).
#
# Because a joint six-factor x three-technology model would have 117
# indicators for N = 297, invariance is tested separately for each ethical
# theory. Sequence: configural -> metric (equal loadings) -> scalar (equal
# loadings and intercepts). Decision rule (Chen, 2007): a decrease in CFI of
# at least .010 together with an increase in RMSEA of at least .015 indicates
# non-invariance. MLR, FIML.
#
# Run from the repository root:
#   Rscript "Analyses/3_factor_IRT_Analyses/09_invariance_technologies.R"
# =============================================================================

suppressPackageStartupMessages({
  library(lavaan)
  library(readxl)
})

base <- "Analyses/3_factor_IRT_Analyses"

# final item set (identical to items_by_theory in discriminant_validity_analysis.R
# and to USEVARIABLES in Analyses/4_SEM/output/secondOrder_ESTA.inp)
items_by_theory <- list(
  Hedonism       = c("hedonism01", "hedonism04", "hedonism05", "hedonism06", "hedonism07", "hedonism08"),
  Utilitarianism = sprintf("utilitarian%02d", 1:9),
  Contractualism = sprintf("contractualist%02d", 1:6),
  Deontology     = c("deontology02", "deontology03", "deontology04", "deontology05", "deontology06", "deontology08"),
  Virtue         = c("virtue01", "virtue02", "virtue03", "virtue04", "virtue05", "virtue08", "virtue09"),
  Relativism     = sprintf("relativist%02d", 1:5)
)
stopifnot(identical(unname(lengths(items_by_theory)), c(6L, 9L, 6L, 6L, 7L, 5L)))

s3 <- readRDS(file.path(base, "outputs_prepareData/questionnaire.rds"))
stopifnot(nrow(s3) == 297)
s4 <- suppressMessages(read_excel("Analyses/4_SEM/data/questionnaire.xlsx"))
stopifnot(nrow(s4) == 579)

techs <- c(NPP = "_NPP", HM = "_SR", SAI = "_SAI")

fit_row <- function(fit, comparison, theory, level) {
  stopifnot(lavInspect(fit, "converged"))
  fm <- fitMeasures(fit, c("chisq.scaled", "df.scaled", "cfi.robust", "rmsea.robust", "srmr"))
  data.frame(comparison = comparison, theory = theory, level = level,
             chisq = fm[[1]], df = fm[[2]], cfi = fm[[3]], rmsea = fm[[4]], srmr = fm[[5]])
}
add_deltas <- function(rows, fits) {
  rows$delta_cfi <- c(NA, diff(rows$cfi))
  rows$delta_rmsea <- c(NA, diff(rows$rmsea))
  rows$delta_chisq <- rows$delta_df <- rows$p_delta <- NA
  for (k in 2:length(fits)) {
    lrt <- lavTestLRT(fits[[k - 1]], fits[[k]], method = "satorra.bentler.2010")
    rows$delta_chisq[k] <- lrt[2, "Chisq diff"]
    rows$delta_df[k] <- lrt[2, "Df diff"]
    rows$p_delta[k] <- lrt[2, "Pr(>Chisq)"]
  }
  rows$noninvariant_chen2007 <- with(rows, !is.na(delta_cfi) & delta_cfi <= -.010 & delta_rmsea >= .015)
  rows
}

# ---- (a) across technologies, within subjects -------------------------------
long_model <- function(items, level) {
  lines <- c()
  for (t in names(techs)) {
    lab <- if (level == "configural") rep("", length(items)) else paste0("l", seq_along(items), "*")
    lab[1] <- ""                                   # marker loading fixed to 1
    lines <- c(lines, sprintf("F_%s =~ %s", t, paste0(lab, items, techs[[t]], collapse = " + ")))
    if (level == "scalar") {
      lines <- c(lines, paste0(items, techs[[t]], " ~ i", seq_along(items), "*1"))
      lines <- c(lines, sprintf("F_%s ~ %s1", t, if (t == "NPP") "0*" else ""))
    }
  }
  # residual covariances of the same item across technologies
  for (it in items) {
    v <- paste0(it, unlist(techs))
    lines <- c(lines, sprintf("%s ~~ %s", v[1], v[2]), sprintf("%s ~~ %s", v[1], v[3]),
               sprintf("%s ~~ %s", v[2], v[3]))
  }
  paste(lines, collapse = "\n")
}

res_tech <- list()
for (th in names(items_by_theory)) {
  items <- items_by_theory[[th]]
  stopifnot(all(as.vector(outer(items, unlist(techs), paste0)) %in% names(s3)))
  d <- as.data.frame(lapply(s3[, as.vector(outer(items, unlist(techs), paste0))], as.numeric))
  fits <- lapply(c("configural", "metric", "scalar"), function(lv)
    sem(long_model(items, lv), data = d, estimator = "MLR", missing = "fiml", meanstructure = TRUE))
  rows <- do.call(rbind, Map(fit_row, fits, "technologies (Study 3)", th, c("configural", "metric", "scalar")))
  res_tech[[th]] <- add_deltas(rows, fits)
}

# ---- (b) SAI narrative (Study 3) vs. SAI descriptive (Study 4) --------------
res_sai <- list()
for (th in names(items_by_theory)) {
  items <- items_by_theory[[th]]
  a <- as.data.frame(lapply(s3[, paste0(items, "_SAI")], as.numeric)); names(a) <- items
  b <- as.data.frame(lapply(s4[, items], as.numeric))
  d <- rbind(cbind(a, format = "narrative (Study 3)"), cbind(b, format = "descriptive (Study 4)"))
  m <- sprintf("F =~ %s", paste(items, collapse = " + "))
  eq <- list(configural = "", metric = "loadings", scalar = c("loadings", "intercepts"))
  fits <- lapply(eq, function(g)
    cfa(m, data = d, group = "format", group.equal = g, estimator = "MLR", missing = "fiml"))
  rows <- do.call(rbind, Map(fit_row, fits, "SAI format (Study 3 vs. 4)", th, names(eq)))
  res_sai[[th]] <- add_deltas(rows, fits)
}

out <- rbind(do.call(rbind, res_tech), do.call(rbind, res_sai))
rownames(out) <- NULL
write.csv(out, file.path(base, "outputs_analyzeData/table_invariance.csv"), row.names = FALSE)
print(within(out, { chisq <- round(chisq, 1); cfi <- round(cfi, 3); rmsea <- round(rmsea, 3);
                    srmr <- round(srmr, 3); delta_cfi <- round(delta_cfi, 3); delta_rmsea <- round(delta_rmsea, 3);
                    delta_chisq <- round(delta_chisq, 1); p_delta <- signif(p_delta, 2) }))
