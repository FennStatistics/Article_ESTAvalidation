# =============================================================================
# prolific_overlap.R
#
# Reviewer 1, point R1-14: were Prolific participants screened for prior
# participation? They were not (no Prolific exclusion filter was set). This
# script quantifies the resulting overlap between the analysed samples by
# comparing Prolific IDs. Only counts are written; no IDs are exported.
#
# Run from the repository root:
#   Rscript "Analyses/5_additionalTests/prolific_overlap/prolific_overlap.R"
# =============================================================================

suppressPackageStartupMessages(library(readxl))

a <- "Analyses"

# Study 1 (scenario pretests): IDs of all recorded sessions (raw JATOS files;
# the analysed n = 117 is a subset, so overlaps are upper bounds).
s1 <- unique(unlist(lapply(list.files(file.path(a, "1_pretestingScenarios/data"),
                                      pattern = "^jatos_results", full.names = TRUE),
  function(f) {
    x <- readLines(f, warn = FALSE)
    regmatches(x, regexpr('(?<=PROLIFIC_PID":")[0-9a-f]{24}', x, perl = TRUE))
  })))
# Study 2-4: analysed samples
s2 <- unique(readRDS(file.path(a, "2_webProbing/output/questionnaire.rds"))$PROLIFIC_PID)
s3 <- unique(readRDS(file.path(a, "3_factor_IRT_Analyses/outputs_prepareData/questionnaire.rds"))$PROLIFIC_PID)
s4 <- unique(suppressMessages(read_excel(file.path(a, "4_SEM/data/questionnaire.xlsx")))$PROLIFIC_PID)

stopifnot(length(s2) == 92, length(s3) == 297, length(s4) == 579)

samples <- list(`Study 1 (raw sessions)` = s1, `Study 2` = s2, `Study 3` = s3, `Study 4` = s4)
pairs <- combn(names(samples), 2)
out <- data.frame(
  sample_a = pairs[1, ], sample_b = pairs[2, ],
  n_a = vapply(pairs[1, ], function(x) length(samples[[x]]), 1L),
  n_b = vapply(pairs[2, ], function(x) length(samples[[x]]), 1L),
  n_shared_ids = apply(pairs, 2, function(p) length(intersect(samples[[p[1]]], samples[[p[2]]]))),
  row.names = NULL
)
print(out)
write.csv(out, file.path(a, "5_additionalTests/prolific_overlap/prolific_overlap_counts.csv"), row.names = FALSE)
