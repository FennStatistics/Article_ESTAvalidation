# =============================================================================
# build_item_crosswalk.R
#
# Item ID crosswalk for the ESTA (Reviewer 1, point R1-01, minor revision R2).
# Traces every item from the initial pool through web probing (Study 2),
# the structural-validity study (Study 3), the final item set and the
# SEM study (Study 4).
#
# Sources of truth (all read directly, nothing typed in by hand except the
# documented decisions in `decisions` below):
#   - initial pool:   Online Study Files/2_webProbing/static/ESTAscale/items ESTA readable.xlsx
#   - Study 2 items:  Online Study Files/2_webProbing/src/js/globalVar_Scales.js
#   - Study 3 items:  Online Study Files/3_factor_IRT_Analyses/src/js/globalVar_Scales.js
#   - Study 4 items:  Online Study Files/4_SEM/src/js/globalVar_Scales.js
#   - Study 4 model:  Analyses/4_SEM/output/secondOrder_ESTA.inp (USEVARIABLES)
#   - probe counts:   Analyses/2_webProbing/output/saturation_summary_by_item.csv
#   - rating before Study 3 (two raters, comprehension / inclusion):
#                     Materials/Item Development History/03_comprehension_ratings_rater1_rater2_2022-10-20.xlsx
#   - Study 3 CFA R2: Analyses/5_additionalTests/item_deletion_log/table_cfa_item_stats.csv
#
# Output (Materials/Item Crosswalk/):
#   item_crosswalk.csv, item_crosswalk.xlsx, item_crosswalk.md,
#   final_item_set_39.csv
# Output (Materials/Item Deletion Log/):
#   item_deletion_log_compact.csv, item_deletion_log_compact.xlsx
#
# Run from the repository root:
#   Rscript "Analyses/5_additionalTests/item_crosswalk/build_item_crosswalk.R"
# =============================================================================

suppressPackageStartupMessages({
  library(readxl)
  library(writexl)
})

root <- "."
if (!dir.exists(file.path(root, "Online Study Files"))) {
  stop("Run this script from the root of the Article_ESTAvalidation repository.")
}
out_dir <- file.path(root, "Materials", "Item Crosswalk")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

clean <- function(x) {
  x <- gsub("[…]|\\.\\.\\.", "", x)          # leading ellipses
  x <- gsub('^"|"$', "", x)
  x <- gsub("\\s+", " ", x)
  trimws(x)
}

# ---- 1. read item lists ------------------------------------------------------
read_js_items <- function(path, anchor = "const ESTA = \\[") {
  txt <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  start <- regexpr(anchor, txt)
  stopifnot(start > 0)
  txt <- substring(txt, start)
  txt <- substring(txt, 1, regexpr("\n\\];", txt))      # end of the ESTA array
  m <- gregexpr('scale:\\s*"([^"]+)"\\s*,\\s*left:\\s*"([^"]*)"\\s*,\\s*right:\\s*"([^"]*)"', txt, perl = TRUE)
  hits <- regmatches(txt, m)[[1]]
  parts <- regmatches(hits, regexec('scale:\\s*"([^"]+)"\\s*,\\s*left:\\s*"([^"]*)"\\s*,\\s*right:\\s*"([^"]*)"', hits, perl = TRUE))
  data.frame(id    = vapply(parts, `[`, "", 2),
             left  = clean(vapply(parts, `[`, "", 3)),
             right = clean(vapply(parts, `[`, "", 4)),
             stringsAsFactors = FALSE)
}

pool <- read_excel(file.path(root, "Online Study Files/2_webProbing/static/ESTAscale/items ESTA readable.xlsx"))
pool <- data.frame(id = clean(pool$scale), left = clean(pool$left), right = clean(pool$right),
                   stringsAsFactors = FALSE)

s2 <- read_js_items(file.path(root, "Online Study Files/2_webProbing/src/js/globalVar_Scales.js"))
s3 <- read_js_items(file.path(root, "Online Study Files/3_factor_IRT_Analyses/src/js/globalVar_Scales.js"))
s4 <- read_js_items(file.path(root, "Online Study Files/4_SEM/src/js/globalVar_Scales.js"))

inp <- paste(readLines(file.path(root, "Analyses/4_SEM/output/secondOrder_ESTA.inp"), warn = FALSE), collapse = " ")
usev <- sub(";.*", "", sub(".*USEVARIABLES\\s*=\\s*", "", inp))
s4_model <- strsplit(trimws(gsub("\\s+", " ", usev)), " ")[[1]]

probes <- read.csv(file.path(root, "Analyses/2_webProbing/output/saturation_summary_by_item.csv"),
                   stringsAsFactors = FALSE)

# comprehension rating of all pool items by two raters (October 2022, before Study 3)
rat_raw <- as.data.frame(suppressMessages(read_excel(
  file.path(root, "Materials/Item Development History/03_comprehension_ratings_rater1_rater2_2022-10-20.xlsx"))))
ratings <- data.frame(
  id            = clean(rat_raw[[1]]),
  to_change     = ifelse(is.na(rat_raw[[6]]), "", trimws(as.character(rat_raw[[6]]))),
  incl_R1       = as.numeric(rat_raw[[7]]),  incl_R2  = as.numeric(rat_raw[[8]]),
  relat_R1      = as.numeric(rat_raw[[9]]),  relat_R2 = as.numeric(rat_raw[[10]]),
  comment       = trimws(paste(ifelse(is.na(rat_raw[[11]]), "", paste0("R1: ", rat_raw[[11]])),
                               ifelse(is.na(rat_raw[[12]]), "", paste0("R2: ", rat_raw[[12]])))),
  stringsAsFactors = FALSE)

cfa_stats <- read.csv(file.path(root, "Analyses/5_additionalTests/item_deletion_log/table_cfa_item_stats.csv"),
                      stringsAsFactors = FALSE)

# ---- 2. integrity checks ----------------------------------------------------
stopifnot(nrow(pool) == 51)
stopifnot(nrow(s2) == 21, all(s2$id %in% pool$id))
stopifnot(nrow(probes) == 21, sum(probes$n_responses) == 644)
stopifnot(nrow(s3) == 46, identical(s3, s4))         # Study 3 and 4 administered the same 46 items
stopifnot(length(s4_model) == 39, all(s4_model %in% s3$id))
stopifnot(nrow(ratings) == 51, setequal(ratings$id, pool$id))

df_cfa <- function(p, k = 6) p * (p + 1) / 2 - (2 * p + k * (k - 1) / 2)
stopifnot(df_cfa(46) == 974, df_cfa(39) == 687)      # Table 4, before / after deletion

# ---- 3. documented decisions -------------------------------------------------
# Mapping pool ID -> Study 3/4 ID (content-based; verified by wording below).
pool_to_s3 <- c(
  setNames(sprintf("relativist%02d", 1:5),     sprintf("relativist%02d", 1:5)),
  setNames(sprintf("contractualist%02d", 1:6), sprintf("contractualist%02d", 1:6)),
  contractualist07 = NA,
  setNames(sprintf("hedonism%02d", 1:9),       sprintf("hedonism%02d", 1:9)),
  setNames(sprintf("utilitarian%02d", 1:4),    sprintf("utilitarian%02d", 1:4)),
  utilitarian05 = NA,
  setNames(sprintf("utilitarian%02d", 5:9),    sprintf("utilitarian%02d", 6:10)),
  setNames(sprintf("deontology%02d", 1:5),     sprintf("deontology%02d", 1:5)),
  deontology06 = NA, deontology07 = NA, deontology08 = NA,
  deontology09 = "deontology06", deontology10 = "deontology07", deontology11 = "deontology08",
  setNames(sprintf("virtue%02d", 1:9),         sprintf("virtue%02d", 1:9))
)
stopifnot(setequal(names(pool_to_s3), pool$id),
          setequal(na.omit(pool_to_s3), s3$id))

probing_decision <- c(
  deontology07     = "deleted: participants could not interpret 'treatment with respect in interactions'",
  deontology08     = "deleted: 'dignity in interactions' unclear / judged not applicable to SAI",
  contractualist03 = "revised: 'unwritten contract' -> 'implicit moral conventions' (comprehension problems)",
  contractualist04 = "revised: 'unspoken promise' -> 'important social norms' (comprehension problems)",
  hedonism02       = "retained, flagged: ambiguous interpretation of 'selfish'",
  hedonism03       = "retained, flagged: divergent scope of 'sacrifices'"
)
# Removed before Study 3: rated as not to be included (not comprehensible for lay
# respondents) by BOTH raters; items rated 0 by only one rater were kept.
both_zero <- ratings$id[ratings$incl_R1 == 0 & ratings$incl_R2 == 0]
pre_s3_removed <- setNames(rep("removed before Study 3: rated not comprehensible by both raters (inclusion 0/0)",
                               length(both_zero)), both_zero)
stopifnot(setequal(both_zero, c("contractualist07", "utilitarian05", "deontology06")))
# Study 3 purification (manuscript Section 3.3; same 7 items absent from the
# Study 4 Mplus USEVARIABLES). IDs are Study 3/4 IDs.
s3_deleted <- c(
  deontology01 = "lowest R2 in all three technologies",
  deontology07 = "strong residual correlation with deontology06 (redundant nature content)",
  hedonism02   = "weak R2 in all three technologies; ambiguous in probing",
  hedonism03   = "lowest R2, high residual variance, residual covariances",
  hedonism09   = "residual covariances with hedonism05/07; conceptually off-target (safety)",
  virtue06     = "lowest R2, within-factor residual correlations",
  virtue07     = "cross-loadings on deontology and utilitarianism"
)
stopifnot(setequal(names(s3_deleted), setdiff(s3$id, s4_model)))

# ---- 4. build crosswalk ------------------------------------------------------
theory_of <- function(id) {
  c(relativist = "Relativism", contractualist = "Contractualism", hedonism = "Hedonism",
    utilitarian = "Utilitarianism", deontology = "Deontology", virtue = "Virtue ethics")[sub("[0-9]+$", "", id)]
}
s3_idx <- match(pool_to_s3[pool$id], s3$id)

final_ids <- character(0)
for (th in unique(sub("[0-9]+$", "", s4_model))) {
  ids <- s3$id[s3$id %in% s4_model & sub("[0-9]+$", "", s3$id) == th]
  final_ids <- c(final_ids, setNames(sprintf("%s%02d", th, seq_along(ids)), ids))
}

cw <- data.frame(
  pool_id              = pool$id,
  theory               = unname(theory_of(pool$id)),
  pool_wording         = paste0(pool$left, " / ", pool$right),
  probed_study2        = ifelse(pool$id %in% s2$id, "yes", "no"),
  n_probe_units        = probes$n_responses[match(pool$id, probes$item)],
  probing_outcome      = unname(ifelse(pool$id %in% names(probing_decision),
                                       probing_decision[pool$id],
                                       ifelse(pool$id %in% s2$id, "retained unchanged", ""))),
  study3_id            = unname(pool_to_s3[pool$id]),
  in_study3            = ifelse(is.na(pool_to_s3[pool$id]), "no", "yes"),
  study3_wording       = ifelse(is.na(s3_idx), "", paste0(s3$left[s3_idx], " / ", s3$right[s3_idx])),
  stringsAsFactors = FALSE
)
# typographic differences (hyphen, spacing) do not count as a wording change
norm_w <- function(x) gsub("\\s+", " ", gsub("-", " ", x))
cw$wording_changed_before_s3 <- ifelse(cw$in_study3 == "yes" & norm_w(cw$pool_wording) != norm_w(cw$study3_wording), "yes",
                                       ifelse(cw$in_study3 == "yes", "no", ""))
cw$removed_before_study3 <- unname(ifelse(cw$pool_id %in% names(pre_s3_removed), pre_s3_removed[cw$pool_id],
                                          ifelse(cw$pool_id %in% c("deontology07", "deontology08"),
                                                 "deleted after probing (Study 2)", "")))
cw$deleted_study3      <- unname(ifelse(!is.na(cw$study3_id) & cw$study3_id %in% names(s3_deleted),
                                        s3_deleted[cw$study3_id], ""))
cw$in_final_set        <- ifelse(!is.na(cw$study3_id) & cw$study3_id %in% s4_model, "yes", "no")
cw$final_id            <- unname(ifelse(cw$in_final_set == "yes", final_ids[cw$study3_id], ""))
cw$in_study4_model     <- cw$in_final_set     # Study 4 administered the 46 and modelled the 39
cw$study3_id[is.na(cw$study3_id)] <- ""
cw$n_probe_units[is.na(cw$n_probe_units)] <- NA
ri <- match(cw$pool_id, ratings$id)
cw$rating_inclusion_R1 <- ratings$incl_R1[ri]
cw$rating_inclusion_R2 <- ratings$incl_R2[ri]
cw$relatability_R1     <- ratings$relat_R1[ri]
cw$relatability_R2     <- ratings$relat_R2[ri]
cw$rating_comment      <- ratings$comment[ri]
# the removal before Study 3 is exactly the set of items with inclusion 0/0
stopifnot(setequal(cw$pool_id[cw$in_study3 == "no" & !cw$pool_id %in% c("deontology07", "deontology08")],
                   both_zero))

# ---- 5. counts ---------------------------------------------------------------
counts <- data.frame(
  stage = c("Initial pool", "After probing deletions", "Administered in Study 3 and 4",
            "Retained after Study 3 purification (= Study 4 model = final set)"),
  n = c(nrow(pool), nrow(pool) - 2, sum(cw$in_study3 == "yes"), sum(cw$in_final_set == "yes"))
)
stopifnot(identical(counts$n, c(51, 49, 46, 39)))
by_theory <- aggregate(cbind(pool = 1, study3 = cw$in_study3 == "yes", final = cw$in_final_set == "yes") ~ theory,
                       data = cw, FUN = sum)
print(counts); print(by_theory)

# ---- 6. write ----------------------------------------------------------------
write.csv(cw, file.path(out_dir, "item_crosswalk.csv"), row.names = FALSE, na = "")
write_xlsx(list(crosswalk = cw, counts = counts, by_theory = by_theory),
           file.path(out_dir, "item_crosswalk.xlsx"))

final <- s3[s3$id %in% s4_model, ]
final <- data.frame(ethical_theory = unname(theory_of(final$id)),
                    item_id = unname(final_ids[final$id]),
                    study3_4_variable = final$id,
                    negative_pole_left = final$left,
                    positive_pole_right = final$right)
ord <- c("Relativism", "Contractualism", "Hedonism", "Utilitarianism", "Deontology", "Virtue ethics")
final <- final[order(match(final$ethical_theory, ord), final$item_id), ]
write.csv(final, file.path(out_dir, "final_item_set_39.csv"), row.names = FALSE)

# ---- 7. compact deletion log --------------------------------------------------
short <- function(id) { i <- match(id, cw$pool_id); cw$pool_wording[i] }
r2_txt <- function(s3id) {
  x <- cfa_stats[cfa_stats$study3_id == s3id, ]
  x <- x[match(c("NPP", "HM", "SAI"), x$technology), ]
  paste0("R2 NPP/HM/SAI = ", paste(sprintf("%.2f", x$r2), collapse = " / "))
}
rating_txt <- function(id) {
  i <- match(id, ratings$id)
  paste0("inclusion R1/R2 = ", ratings$incl_R1[i], "/", ratings$incl_R2[i],
         "; relatability R1/R2 = ", ratings$relat_R1[i], "/", ratings$relat_R2[i],
         ifelse(nchar(ratings$comment[i]) > 0, paste0("; ", ratings$comment[i]), ""))
}
src_rating <- "Materials/Item Development History/03_comprehension_ratings_rater1_rater2_2022-10-20.xlsx"
src_probe  <- "Analyses/2_webProbing (manuscript Section 3.2)"
src_cfa    <- "Analyses/5_additionalTests/item_deletion_log/table_cfa_item_stats.csv (manuscript Section 3.3)"
pool_of_s3 <- function(s3id) cw$pool_id[match(s3id, cw$study3_id)]

log_rows <- list()
add <- function(stage, pool_id, action, criterion, evidence, source) {
  i <- match(pool_id, cw$pool_id)
  log_rows[[length(log_rows) + 1]] <<- data.frame(
    stage = stage, pool_id = pool_id, study3_id = cw$study3_id[i], final_id = cw$final_id[i],
    theory = cw$theory[i], item_pool_wording = cw$pool_wording[i],
    action = action, criterion = criterion, evidence = evidence, source = source,
    stringsAsFactors = FALSE)
}
# Stage 1: web probing (Study 2)
add("1 Web probing (Study 2)", "deontology07", "deleted", "comprehension problems",
    "participants could not interpret 'treatment with respect in interactions'", src_probe)
add("1 Web probing (Study 2)", "deontology08", "deleted", "comprehension problems / not applicable",
    "'dignity in interactions' unclear; judged not applicable to SAI", src_probe)
add("1 Web probing (Study 2)", "contractualist03", "revised", "comprehension problems",
    "'unwritten contract' -> 'implicit moral conventions'", src_probe)
add("1 Web probing (Study 2)", "contractualist04", "revised", "comprehension problems",
    "'unspoken promise' -> 'important social norms'", src_probe)
add("1 Web probing (Study 2)", "hedonism02", "flagged (kept)", "ambiguous interpretation",
    "'selfish' read at personal vs. societal scope; deleted later in Study 3", src_probe)
add("1 Web probing (Study 2)", "hedonism03", "flagged (kept)", "ambiguous interpretation",
    "'sacrifices' read at personal vs. collective scope; deleted later in Study 3", src_probe)
# Stage 2: comprehension rating before Study 3
for (id in both_zero)
  add("2 Comprehension rating before Study 3", id, "removed", "rated not comprehensible by both raters",
      rating_txt(id), src_rating)
reworded <- cw$pool_id[cw$wording_changed_before_s3 == "yes" & !cw$pool_id %in% c("contractualist03", "contractualist04")]
for (id in reworded) {
  i <- match(id, cw$pool_id)
  add("2 Comprehension rating before Study 3", id, "revised", "wording made more concrete / precise",
      paste0("'", cw$pool_wording[i], "' -> '", cw$study3_wording[i], "'; ", rating_txt(id)), src_rating)
}
# Stage 3: Study 3 purification
for (s3id in names(s3_deleted))
  add("3 Scale purification (Study 3)", pool_of_s3(s3id), "deleted", s3_deleted[[s3id]], r2_txt(s3id), src_cfa)
add("3 Scale purification (Study 3)", pool_of_s3("deontology02"), "retained despite flag",
    "cross-loading with hedonism", paste0(r2_txt("deontology02"), "; retained for the theoretical centrality of autonomy"), src_cfa)
dlog <- do.call(rbind, log_rows)
stopifnot(sum(dlog$action %in% c("deleted", "removed")) == 51 - 39)

dl_dir <- file.path(root, "Materials", "Item Deletion Log")
write.csv(dlog, file.path(dl_dir, "item_deletion_log_compact.csv"), row.names = FALSE)
write_xlsx(list(deletion_log = dlog,
                counts = rbind(counts, data.frame(stage = "Study 4 (external validity): no further deletions", n = 39))),
           file.path(dl_dir, "item_deletion_log_compact.xlsx"))
print(table(dlog$stage, dlog$action))

md_esc <- function(x) { x[is.na(x)] <- ""; gsub("\\|", "/", x) }
md_cols <- c("pool_id", "theory", "pool_wording", "probed_study2", "n_probe_units", "probing_outcome",
             "removed_before_study3", "study3_id", "wording_changed_before_s3", "deleted_study3",
             "final_id", "in_study4_model")
md <- c("# ESTA item crosswalk",
        "",
        "Generated by `Analyses/5_additionalTests/item_crosswalk/build_item_crosswalk.R` (do not edit by hand).",
        "",
        "## Item counts per stage", "",
        "| Stage | n |", "|---|---|",
        paste0("| ", counts$stage, " | ", counts$n, " |"),
        "",
        "| Theory | Pool | Study 3/4 | Final |", "|---|---|---|---|",
        paste0("| ", by_theory$theory, " | ", by_theory$pool, " | ", by_theory$study3, " | ", by_theory$final, " |"),
        "",
        "Degrees of freedom of the six-factor first-order CFA (Table 4): 46 indicators -> df = 974; 39 indicators -> df = 687.",
        "",
        "## Crosswalk", "",
        paste0("| ", paste(md_cols, collapse = " | "), " |"),
        paste0("|", paste(rep("---", length(md_cols)), collapse = "|"), "|"),
        apply(cw[, md_cols], 1, function(r) paste0("| ", paste(md_esc(trimws(r)), collapse = " | "), " |")),
        "",
        "Full wording at each stage (including `study3_wording`) is in `item_crosswalk.csv` / `.xlsx`.")
writeLines(md, file.path(out_dir, "item_crosswalk.md"), useBytes = TRUE)
cat("Crosswalk written to", normalizePath(out_dir), "\n")
