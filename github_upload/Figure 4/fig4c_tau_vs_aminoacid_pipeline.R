# =============================================================================
# FIGURE 4c: Taurine vs Amino Acid conjugated bile acids across life stages
# (all samples, feces, sorted by Taurine) - file prep + plot in one script
#
# Prepared 2026-12-22 from bile_acid_pipeline.R (version of 2026-12-22, which
# contains Section 7N). Copied code is unchanged, except that the Section 3 call is commented out
# and comments about the manual annotation were added.
#
# What is in this script, in run order:
#   Global config + helpers  (classification rules, life stage order)
#   Sections 1-5C            build every intermediate file, from the FBMN feature
#                            table and PanReDU metadata through to the bile acid
#                            feature table, classification lookup and sample lists
#   Plot helpers             compute_stacked_bar_data(), plot_stacked_bar_by_group()
#   Section 7N               the Figure 4c plot (Taurine vs Amino Acid, all samples)
#
# Updated 2026-12-23: Section 2B added (removes samples deposited twice).
# Figure 4c = feature intensity plots/stacked_bar_tau_aminoacid_all_taurine_sorted_Feces.pdf
#
# Input files that must be in the working folder (see README.md):
#   featuretable_reformatted_precursorintensity.csv   (GNPS2 FBMN)
#   filtered_dataset.csv                              (PanReDU download, 2026-06-18)
#   postmassql_library_matches.xlsx                   (GNPS2 MassQL post-analysis)
#   postmassql_library_matches_labelled.csv              (filtered AND annotated by hand)
# =============================================================================

# Set the working directory to the folder that holds the input files:
# setwd("path/to/your/working/folder")

# setwd("path/to/your/working/folder")

library(data.table)
library(readxl)
library(ggplot2)
library(scales)


# =============================================================================
# GLOBAL CONFIG
# =============================================================================

# Scans manually excluded due to chimeric spectra (identified in spectral review)
EXCLUDE_SCANS <- c(497026, 351054, 199460, 215160)

# Scans manually reclassified into the Amino Acid/Amine/Alcohol group,
# overriding whatever the Label 1 text pattern-matching would otherwise say -
# these compounds (nitrophenol, glycolic acid, salicylic acid derivatives,
# indole ethanol, etc.) don't share a common text pattern with the rest of
# the class, so they're matched by scan ID instead
AMINO_ACID_MANUAL_OVERRIDE_SCANS <- c(380556, 452331, 303435, 327257, 370481, 358279, 344455, 364268)

classify_conjugation <- function(annot) {
  annot[, conjugation_class := fcase(
    scan %in% AMINO_ACID_MANUAL_OVERRIDE_SCANS,                             "Amino Acid/Amine/Alcohol Conjugates",
    is.na(conjugation),                                                     "Miscellaneous",
    grepl("glycine",                     conjugation, ignore.case = TRUE), "Glycine Conjugates",
    grepl("^AA ?:|^P ?:|monoamine|aminophenol", conjugation, ignore.case = TRUE), "Amino Acid/Amine/Alcohol Conjugates",
    grepl("taurine",                     conjugation, ignore.case = TRUE), "Taurine Conjugates",
    grepl("unconjugated",                conjugation, ignore.case = TRUE), "Unconjugated",
    grepl("candidate",                   conjugation, ignore.case = TRUE), "Candidate",
    default = "Miscellaneous"
  )]
  return(annot)
}

# Dynamic chronological life stage ordering (derived from data, not hardcoded)
get_lifestage_order <- function(lifestages) {
  # BUGFIX: an open-ended "under N" bracket like "Infancy (<2 yrs)" used to
  # parse to the number 2 (the first digit found in the string) - the exact
  # same value as "Early Childhood (2 yrs < x <=8 yrs)"'s own lower bound.
  # That tie was broken by whichever label happened to appear FIRST in
  # unique(merged$LifeStage), which depends on row order in the data - so
  # the same two life stages could silently swap places between runs, e.g.
  # the full 1187-sample set vs. the 469-sample healthy subset in Section
  # 7L, even though this function itself never changed. Fixed: an open
  # "less-than" bracket now correctly gets a lower bound of 0, since it
  # means "younger than N" (i.e. starts at 0), not N itself - so Infancy
  # always sorts strictly before Early Childhood, with no more accidental
  # ties.
  get_min_age <- function(x) {
    if (grepl("\\(<", x)) return(0)
    nums <- regmatches(x, gregexpr("[0-9]+", x))[[1]]
    if (length(nums) == 0) return(0)
    return(as.integer(nums[1]))
  }
  lifestages[order(sapply(lifestages, get_min_age))]
}




# =============================================================================
# SECTION 1: Build merged_dataset.csv
# Transposes the raw FBMN feature table (features as columns -> samples as
# columns) and merges it with PanReDU's filtered metadata table, matching on
# shortened filename derived from each file's USI/path.
#
# INPUT:  featuretable_reformatted_precursorintensity.csv, filtered_dataset.csv
# OUTPUT: merged_dataset.csv
# =============================================================================

run_section1_build_merged_dataset <- function() {

  FEATURE_TABLE    <- "featuretable_reformatted_precursorintensity.csv"
  FILTERED_DATASET <- "filtered_dataset.csv"
  OUT_MERGED       <- "merged_dataset.csv"

  cat("Loading feature table...\n")
  ft <- fread(FEATURE_TABLE)

  id_cols <- c("row ID", "row m/z", "row retention time")
  sample_cols <- setdiff(names(ft), id_cols)

  feature_labels <- paste0(
    ft[["row ID"]], "_mz", ft[["row m/z"]], "_rt", ft[["row retention time"]]
  )

  cat("Transposing...\n")
  mat <- as.matrix(ft[, ..sample_cols])
  mat_t <- t(mat)
  ft_t <- as.data.table(mat_t)
  setnames(ft_t, feature_labels)

  shortened_samples <- sub(" Peak area$", "", sample_cols)
  ft_t[, shortened_filename := shortened_samples]
  setcolorder(ft_t, c("shortened_filename", feature_labels))

  cat(sprintf("Transposed feature table: %d samples x %d features\n",
              nrow(ft_t), length(feature_labels)))

  cat("Loading filtered dataset...\n")
  fd <- fread(FILTERED_DATASET)
  fd[, shortened_filename := basename(filename)]

  cat("Merging...\n")
  merged <- merge(fd, ft_t, by = "shortened_filename", all = FALSE)

  cat(sprintf("filtered_dataset rows: %d | feature table samples: %d | merged rows: %d\n",
              nrow(fd), nrow(ft_t), nrow(merged)))

  fwrite(merged, OUT_MERGED)
  cat("Saved ->", OUT_MERGED, "\n")
}

run_section1_build_merged_dataset()


# =============================================================================
# SECTION 2: Resolve ambiguous USI duplicates (ccms_peak/ vs peak/)
# Some samples have two USIs in filtered_dataset.csv (one under ccms_peak/,
# one under peak/) that collapse to the same shortened filename after the
# merge. Keeps only the ccms_peak/ version for these collisions.
#
# INPUT:  merged_dataset.csv
# OUTPUT: merged_dataset_ccms_only.csv
# =============================================================================

run_section2_resolve_ccms_duplicates <- function() {

  MERGED_DATASET <- "merged_dataset.csv"
  OUT_PATH       <- "merged_dataset_ccms_only.csv"

  cat("Loading merged dataset...\n")
  merged <- fread(MERGED_DATASET)

  dup_check <- merged[, .(n_unique_usi = uniqueN(USI)), by = shortened_filename]
  ambiguous_names <- dup_check[n_unique_usi > 1, shortened_filename]
  cat(sprintf("Ambiguous shortened filenames found: %d\n", length(ambiguous_names)))

  merged[, is_ambiguous := shortened_filename %in% ambiguous_names]
  merged[, is_ccms := grepl("ccms_peak", USI, fixed = TRUE)]

  before_n <- nrow(merged)
  merged_clean <- merged[!is_ambiguous | (is_ambiguous & is_ccms)]

  leftover_dupes <- merged_clean[shortened_filename %in% ambiguous_names, .N, by = shortened_filename][N > 1]
  if (nrow(leftover_dupes) > 0) {
    cat(sprintf("WARNING: %d shortened filenames still ambiguous (no ccms_peak/ version found)\n",
                nrow(leftover_dupes)))
    print(leftover_dupes)
  }

  merged_clean[, is_ambiguous := NULL]
  merged_clean[, is_ccms := NULL]

  cat(sprintf("Rows before: %d | removed: %d | remaining: %d\n",
              before_n, before_n - nrow(merged_clean), nrow(merged_clean)))

  fwrite(merged_clean, OUT_PATH)
  cat("Saved ->", OUT_PATH, "\n")
}

run_section2_resolve_ccms_duplicates()


# =============================================================================
# SECTION 2B: Remove samples deposited twice (added 2026-12-23)
#
# The samples of MSV000084794 (.mzML) are also deposited as ST002320 (.mzXML)
# under the same names. Section 2 does not catch these because the file
# extensions differ, so each sample would be counted twice. For every name found
# in both datasets, the MSV000084794 copy is kept and the ST002320 copy removed.
# Only these two datasets are compared (other studies may reuse sample names).
#
# INPUT:  merged_dataset_ccms_only.csv
# OUTPUT: merged_dataset_ccms_only.csv (overwritten without the repeats)
#         removed_repeated_deposit_samples.csv
# =============================================================================

run_section2b_remove_repeated_deposits <- function(keep_accession = "MSV000084794",
                                                   drop_accession = "ST002320") {
  dt <- fread("merged_dataset_ccms_only.csv")
  stem <- sub("\\.(mzML|mzXML)$", "", dt$shortened_filename)
  is_repeat <- dt$ATTRIBUTE_DatasetAccession == drop_accession &
    stem %in% stem[dt$ATTRIBUTE_DatasetAccession == keep_accession]
  cat(sprintf("[2B] Removing %d %s samples that repeat %s samples\n",
              sum(is_repeat), drop_accession, keep_accession))
  if (any(is_repeat)) {
    fwrite(dt[is_repeat, .(shortened_filename, ATTRIBUTE_DatasetAccession, USI, LifeStage)],
           "removed_repeated_deposit_samples.csv")
    fwrite(dt[!is_repeat], "merged_dataset_ccms_only.csv")
  }
}

run_section2b_remove_repeated_deposits()


# =============================================================================
# SECTION 3: Clean MassQL results
# Keeps only rows that passed a bile acid query, and removes rows that
# matched more than one query (chimeric/ambiguous). Also excludes manually
# flagged scans identified during spectral review (chimeric spectra).
#
# INPUT:  postmassql_library_matches.xlsx
# OUTPUT: postmassql_library_matches_clean.csv
#
# NOTE: this section shows how the MassQL results were filtered. Its call is
# commented out below: it writes the unlabelled table. Labels were then added
# by hand, and the supplied postmassql_library_matches_labelled.csv is that
# annotated copy, which the later sections read.
# =============================================================================

run_section3_clean_massql <- function() {

  MASSQL_RESULTS <- "postmassql_library_matches.xlsx"
  OUT_PATH       <- "postmassql_library_matches_clean.csv"

  # Scans manually excluded due to chimeric spectra (identified in spectral review)
  EXCLUDE_SCANS <- c(497026, 351054, 199460, 215160)

  cat("Loading MassQL results...\n")
  massql <- read_excel(MASSQL_RESULTS, skip = 8)
  massql <- as.data.table(massql)
  massql[, scan := as.integer(`#Scan#`)]

  before_n <- nrow(massql)

  massql <- massql[!scan %in% EXCLUDE_SCANS]

  # a. Keep only rows that passed a query
  massql_passed <- massql[query_validation != "Did not pass any selected query"]
  cat(sprintf("Rows after removing 'did not pass': %d\n", nrow(massql_passed)))

  # b. Remove rows that matched more than one query
  massql_passed[, n_queries_matched := lengths(strsplit(query_validation, ",\\s*"))]
  massql_clean <- massql_passed[n_queries_matched == 1]
  cat(sprintf("Rows after removing multi-query matches: %d\n", nrow(massql_clean)))

  massql_clean[, scan := NULL]
  massql_clean[, n_queries_matched := NULL]

  cat(sprintf("Final row count: %d (started at %d)\n", nrow(massql_clean), before_n))

  fwrite(massql_clean, OUT_PATH)
  cat("Saved ->", OUT_PATH, "\n")
}

# run_section3_clean_massql()   # NOT run: the supplied file already has the manual labels (see note above)


# #############################################################################
# MANUAL ANNOTATION - READ BEFORE RUNNING SECTION 4 ONWARD
#
# The file postmassql_library_matches_labelled.csv used from here on was annotated
# BY HAND by the author. This script does not create the labels. After the
# MassQL results were filtered, two columns were filled in manually per scan:
#     Label 1 = conjugation (e.g. Taurine, Glycine, amino acid, Unconjugated)
#     Label 2 = hydroxylation (e.g. Dihydro, Trihydro)
# Use the supplied copy (source_files.zip).
#   Sections 4 and 5B use its scan numbers and row counts.
#   Section 5C uses Label 1 and Label 2 to build classification_lookup.csv,
#   which the Figure 4c plot reads.
# #############################################################################


# =============================================================================
# SECTION 4: Trim merged dataset down to bile acid features only
# The full merged dataset has ~89k feature columns - keeps only the ones
# that correspond to a scan in the cleaned MassQL results, so the table is
# small enough to inspect manually.
#
# INPUT:  merged_dataset_ccms_only.csv, postmassql_library_matches_labelled.csv
# OUTPUT: merged_dataset_bileacid_features.csv
# =============================================================================

run_section4_trim_to_bileacid_features <- function() {

  MERGED_DATASET <- "merged_dataset_ccms_only.csv"
  MASSQL_CLEAN   <- "postmassql_library_matches_labelled.csv"
  OUT_PATH       <- "merged_dataset_bileacid_features.csv"

  cat("Loading MassQL clean file...\n")
  massql_clean <- fread(MASSQL_CLEAN)
  wanted_scans <- unique(massql_clean$`#Scan#`)
  cat(sprintf("Unique scans to keep: %d\n", length(wanted_scans)))

  merged_header <- fread(MERGED_DATASET, nrows = 0)
  all_cols <- names(merged_header)
  feature_cols <- grep("_mz.*_rt", all_cols, value = TRUE)
  meta_cols <- setdiff(all_cols, feature_cols)

  keep_feature_cols <- feature_cols[sub("_mz.*", "", feature_cols) %in% as.character(wanted_scans)]
  cat(sprintf("Feature columns kept: %d of %d\n", length(keep_feature_cols), length(feature_cols)))

  cat("Loading merged dataset (selected columns only)...\n")
  merged <- fread(MERGED_DATASET, select = c(meta_cols, keep_feature_cols))

  fwrite(merged, OUT_PATH)
  cat(sprintf("Saved -> %s (%d rows x %d cols)\n", OUT_PATH, nrow(merged), ncol(merged)))
}

run_section4_trim_to_bileacid_features()


# =============================================================================
# SECTION 5 (OPTIONAL): Trace MassQL scans back to sample USIs
# For each scan/feature that passed a query, finds which samples actually
# detected it (non-zero peak area) and attaches that sample's USI.
#
# INPUT:  merged_dataset_ccms_only.csv, postmassql_library_matches.xlsx
# OUTPUT: massql_matches_with_usi.csv
# =============================================================================

run_section5_trace_scan_to_usi <- function() {

  MERGED_DATASET   <- "merged_dataset_ccms_only.csv"
  MASSQL_RESULTS   <- "postmassql_library_matches.xlsx"
  OUT_MASSQL_USI   <- "massql_matches_with_usi.csv"

  cat("Loading merged dataset...\n")
  merged <- fread(MERGED_DATASET)

  feature_cols <- grep("_mz.*_rt", names(merged), value = TRUE)
  scan_ids <- sub("_mz.*", "", feature_cols)

  mat_t <- as.matrix(merged[, ..feature_cols])
  colnames(mat_t) <- scan_ids
  USI_vec <- merged$USI
  shortened_samples <- merged$shortened_filename

  rm(merged)
  gc()

  cat("Loading MassQL results...\n")
  massql <- read_excel(MASSQL_RESULTS, skip = 8)
  massql <- as.data.table(massql)
  massql[, scan := as.integer(`#Scan#`)]
  massql <- massql[query_validation != "Did not pass any selected query"]

  wanted_scans <- unique(massql$scan)
  cat(sprintf("%d unique scans to trace\n", length(wanted_scans)))

  keep_cols <- colnames(mat_t) %in% as.character(wanted_scans)
  mat_t_small <- mat_t[, keep_cols, drop = FALSE]
  rm(mat_t)
  gc()

  cat("Tracing scans to samples/USIs...\n")
  records <- list()
  for (scan_chr in colnames(mat_t_small)) {
    col_vals <- mat_t_small[, scan_chr]
    hit_idx <- which(col_vals != 0)
    if (length(hit_idx) == 0) next
    records[[scan_chr]] <- data.table(
      scan = as.integer(scan_chr),
      shortened_filename = shortened_samples[hit_idx],
      USI = USI_vec[hit_idx],
      peak_area = col_vals[hit_idx]
    )
  }
  scan_to_usi <- rbindlist(records)
  cat(sprintf("Scan-sample hits found: %d\n", nrow(scan_to_usi)))

  out <- merge(massql, scan_to_usi, by = "scan", all.x = TRUE, allow.cartesian = TRUE)

  fwrite(out, OUT_MASSQL_USI)
  cat("Saved ->", OUT_MASSQL_USI, "\n")
}

run_section5_trace_scan_to_usi()


# Uses the HAND-ANNOTATED postmassql_library_matches_labelled.csv (see the note before Section 4).
# =============================================================================
# SECTION 5B: Pipeline summary statistics
#
# Tracks the funnel of numbers through the whole pipeline: how many samples
# had usable life stage metadata, how many library matches came back from
# GNPS spectral search, and how many of those passed the MassQL bile acid
# queries. Saved as a CSV and copied into the plot output folder so the
# results carry this context alongside them.
#
# INPUT:  filtered_dataset.csv, postmassql_library_matches.xlsx,
#         postmassql_library_matches_labelled.csv
# OUTPUT: pipeline_summary_stats.csv (project root, and copied into
#         "feature intensity plots/")
# =============================================================================

run_section5b_pipeline_summary_stats <- function() {

  FILTERED_DATASET <- "filtered_dataset.csv"
  MASSQL_RAW        <- "postmassql_library_matches.xlsx"
  MASSQL_CLEAN       <- "postmassql_library_matches_labelled.csv"

  cat("Computing pipeline summary statistics...\n")

  # ---- Sample / life stage coverage ----
  fd <- fread(FILTERED_DATASET)
  n_samples_total <- nrow(fd)
  n_samples_missing_lifestage <- sum(fd$LifeStage == "missing value", na.rm = TRUE)
  n_samples_with_lifestage <- n_samples_total - n_samples_missing_lifestage

  # ---- Library matches (raw, before MassQL filtering) ----
  massql_raw <- read_excel(MASSQL_RAW, skip = 8)
  massql_raw <- as.data.table(massql_raw)
  n_library_match_rows <- nrow(massql_raw)
  n_library_match_scans <- uniqueN(massql_raw$`#Scan#`)

  # ---- MassQL hits (passed at least one bile acid query) ----
  n_massql_hit_rows <- nrow(massql_raw[query_validation != "Did not pass any selected query"])
  n_massql_hit_scans <- uniqueN(massql_raw[query_validation != "Did not pass any selected query"]$`#Scan#`)

  # ---- Final clean set (single-query matches only, chimeric scans excluded) ----
  massql_clean <- fread(MASSQL_CLEAN)
  n_final_clean_rows <- nrow(massql_clean)
  n_final_clean_scans <- uniqueN(massql_clean$`#Scan#`)

  stats <- data.table(
    metric = c(
      "Total samples in filtered_dataset.csv",
      "Samples with a usable LifeStage annotation",
      "Samples with LifeStage == 'missing value'",
      "Total library match rows (raw GNPS spectral search, all scans)",
      "Unique scans with >=1 library match",
      "MassQL hit rows (passed >=1 bile acid query)",
      "Unique scans passing >=1 MassQL bile acid query",
      "Final clean rows (single-query match, chimeric scans excluded)",
      "Final clean unique scans used in downstream analysis"
    ),
    value = c(
      n_samples_total,
      n_samples_with_lifestage,
      n_samples_missing_lifestage,
      n_library_match_rows,
      n_library_match_scans,
      n_massql_hit_rows,
      n_massql_hit_scans,
      n_final_clean_rows,
      n_final_clean_scans
    )
  )

  print(stats)

  fwrite(stats, "pipeline_summary_stats.csv")
  cat("Saved -> pipeline_summary_stats.csv\n")

  # Copy into the plot output folder so the results have this context
  for (d in "feature intensity plots") {
    dir.create(d, showWarnings = FALSE, recursive = TRUE)
    file.copy("pipeline_summary_stats.csv", file.path(d, "pipeline_summary_stats.csv"), overwrite = TRUE)
  }
  cat("Copied pipeline_summary_stats.csv into the plot output folder\n")
}

run_section5b_pipeline_summary_stats()


# Uses the HAND-ANNOTATED postmassql_library_matches_labelled.csv (see the note before Section 4).
# =============================================================================
# SECTION 5C: Classification audit sheet
#
# Exports every scan alongside its raw Label 1/Label 2 text AND the class it
# actually got assigned to by classify_conjugation() - a QC/review sheet so
# misclassifications (typos in Label 1, unhandled wording, scans that should
# have been excluded but weren't) can be caught by eye rather than only
# surfacing later when a plot looks wrong.
#
# INPUT:  postmassql_library_matches_labelled.csv
# OUTPUT: classification_audit.csv (project root)
# =============================================================================

run_section5c_classification_audit <- function() {

  MASSQL_CLEAN <- "postmassql_library_matches_labelled.csv"

  massql_raw <- fread(MASSQL_CLEAN)
  massql_raw[, scan := as.integer(`#Scan#`)]

  # ---- Identify exclusions WITH reasons, before dropping anything ----
  label1_flag <- grepl("chimeric|false positive", massql_raw$`Label 1`, ignore.case = TRUE)
  label1_flag[is.na(label1_flag)] <- FALSE
  massql_raw[, is_label1_flagged := label1_flag]
  massql_raw[, is_hardcoded := scan %in% EXCLUDE_SCANS]
  massql_raw[, exclusion_reason := fcase(
    is_hardcoded & is_label1_flagged, "Hardcoded exclusion list + Label 1 flag",
    is_hardcoded,                     "Hardcoded exclusion list",
    is_label1_flagged,                "Label 1 flag (chimeric/false positive)",
    default = NA_character_
  )]

  excluded <- unique(massql_raw[!is.na(exclusion_reason),
                                 .(scan, conjugation = `Label 1`, exclusion_reason, Compound_Name)])
  excluded <- excluded[order(scan)]

  massql_kept <- massql_raw[is.na(exclusion_reason)]

  # ---- Classify everything that survived exclusion ----
  annot <- unique(massql_kept[, .(scan, conjugation = `Label 1`, hydroxylation = `Label 2`,
                                   Compound_Name)])
  annot <- classify_conjugation(annot)

  class_counts <- annot[, .N, by = conjugation_class][order(-N)]

  cat(sprintf("\nExcluded scans: %d\n", nrow(excluded)))
  cat("Class counts (post-exclusion):\n")
  print(class_counts)

  # =========================================================================
  # OUTPUT 1: classification_lookup.csv - flat, machine-readable single
  # source of truth. Every graphing section (6A/6B/6D/7A/7B) reads from this
  # directly instead of independently re-deriving classification.
  # =========================================================================
  lookup <- annot[, .(scan, conjugation, conjugation_class, hydroxylation)]
  fwrite(lookup, "classification_lookup.csv")
  cat("Saved -> classification_lookup.csv (single source of truth for downstream sections)\n")

  # =========================================================================
  # OUTPUT 2: classification_audit.csv - human-readable, section-header-per-
  # class format, PLUS an excluded/ambiguous block at the top
  # =========================================================================
  out_path <- "classification_audit.csv"
  # fwrite() only accepts a file PATH, not an open connection - write headers
  # manually via cat(), then append data rows via fwrite(..., append = TRUE)
  writeLines("", out_path)  # create/clear the file

  col_names <- c("conjugation", "hydroxylation", "Compound_Name", "scan")

  cat(sprintf("=== EXCLUDED / AMBIGUOUS (%d scans) ===\n", nrow(excluded)), file = out_path, append = TRUE)
  cat(paste(names(excluded), collapse = ","), "\n", file = out_path, append = TRUE, sep = "")
  fwrite(excluded, out_path, append = TRUE, col.names = FALSE)
  cat("\n", file = out_path, append = TRUE)

  for (cls in class_counts$conjugation_class) {
    block <- annot[conjugation_class == cls, ..col_names][order(scan)]
    cat(sprintf("=== %s (%d scans) ===\n", cls, nrow(block)), file = out_path, append = TRUE)
    cat(paste(col_names, collapse = ","), "\n", file = out_path, append = TRUE, sep = "")
    fwrite(block, out_path, append = TRUE, col.names = FALSE)
    cat("\n", file = out_path, append = TRUE)
  }

  cat("Saved ->", out_path, "\n")
}

run_section5c_classification_audit()


# =============================================================================
# SHARED HELPERS for Sections 7E/7F/7G: per-sample stacked bar plots
#
# All three sections plot ONE BAR PER SAMPLE, using the same class_share
# calculation as Sections 7C/7D (row-sum normalize each feature by sample
# TIC, then SUM within group per sample).
#
# ORDERING: samples are grouped by life stage (chronological blocks), then
# sorted by DESCENDING UNCONJUGATED SHARE within each block - not by TIC.
# This sort key is computed ONCE from the full (unfiltered) conjugation
# breakdown regardless of what's actually being plotted (all classes,
# selected classes, or hydroxylation), so the same sample sits at the same
# x-position across all three plot families - they stay directly comparable
# side by side. Sorting within life-stage blocks (rather than globally)
# means each block still resets and re-descends - a "sawtooth" rather than
# one continuous smooth curve. See note below for a smoother alternative.
#
# LABELING: no colored strip panel - life stage is shown as plain diagonal
# axis tick labels at each block's midpoint, with a light dashed vertical
# line marking each life-stage boundary.
# =============================================================================

compute_stacked_bar_data <- function(group_col, exclude_zero_signal = TRUE) {
  MERGED_BILEACID <- "merged_dataset_bileacid_features.csv"
  annot <- fread("classification_lookup.csv")
  merged <- fread(MERGED_BILEACID)
  sample_id_col <- "shortened_filename"

  if (!"UBERONBodyPartName" %in% names(merged)) {
    stop("UBERONBodyPartName column not found in merged_dataset_bileacid_features.csv")
  }

  feature_cols <- grep("_mz.*_rt", names(merged), value = TRUE)
  scan_ids     <- as.integer(sub("_mz.*", "", feature_cols))
  keep              <- scan_ids %in% annot$scan
  feature_cols_keep <- feature_cols[keep]
  scan_ids_keep     <- scan_ids[keep]

  # Always pull conjugation_class too (even if group_col is something else),
  # since it's needed as the universal Unconjugated-based sort key
  needed_cols <- unique(c("scan", group_col, "conjugation_class"))
  col_annot <- data.table(col = feature_cols_keep, scan = scan_ids_keep)
  col_annot <- merge(col_annot, unique(annot[, ..needed_cols]), by = "scan")

  # ---- Classify sample type: Blood (incl. Serum), Feces, Urine ----
  merged[, SampleTypeGroup := fcase(
    grepl("blood|serum",       UBERONBodyPartName, ignore.case = TRUE), "Blood",
    grepl("feces|fecal|stool", UBERONBodyPartName, ignore.case = TRUE), "Feces",
    grepl("urine",             UBERONBodyPartName, ignore.case = TRUE), "Urine",
    default = NA_character_
  )]

  # ---- Report unclassified sample types - never silently drop ----
  unclassified <- merged[is.na(SampleTypeGroup), .N, by = UBERONBodyPartName][order(-N)]
  if (nrow(unclassified) > 0) {
    cat(sprintf("\nWARNING: %d sample(s) with UBERONBodyPartName not matched to Blood/Feces/Urine:\n",
                sum(unclassified$N)))
    print(unclassified)
    fwrite(unclassified, "feature intensity plots/unclassified_sample_types.csv")
  } else {
    cat("All samples classified into Blood/Feces/Urine - none unclassified.\n")
  }

  lifestage_order <- get_lifestage_order(unique(merged$LifeStage))

  dt <- merged[, c("SampleTypeGroup", "LifeStage", sample_id_col, feature_cols_keep), with = FALSE]
  dt_long <- melt(dt, id.vars = c("SampleTypeGroup", "LifeStage", sample_id_col),
                   variable.name = "col", value.name = "peak_area")
  dt_long[, col := as.character(col)]
  dt_long <- merge(dt_long, col_annot, by = "col")
  dt_long[is.na(peak_area), peak_area := 0]
  setnames(dt_long, sample_id_col, "sample_id")
  dt_long[, LifeStage := factor(LifeStage, levels = lifestage_order)]

  # ---- Row-sum (TIC) normalize per sample ----
  sample_totals <- dt_long[, .(TIC = sum(peak_area, na.rm = TRUE)),
                            by = .(sample_id, SampleTypeGroup, LifeStage)]
  dt_long <- merge(dt_long, sample_totals[, .(sample_id, TIC)], by = "sample_id")
  dt_long[, norm_value := fifelse(TIC == 0, 0, peak_area / TIC)]

  # ---- SUM within group, per sample (the value that gets plotted) ----
  group_share <- dt_long[, .(group_share = sum(norm_value, na.rm = TRUE)),
                          by = c("sample_id", "SampleTypeGroup", group_col)]

  # ---- Universal sort key: Unconjugated share, ALWAYS from conjugation_class,
  # regardless of what group_col is being plotted - keeps sample ordering
  # identical (and therefore comparable) across 7E/7F/7G ----
  unconj_share <- dt_long[conjugation_class == "Unconjugated",
                           .(unconjugated_share = sum(norm_value, na.rm = TRUE)), by = sample_id]
  sample_totals <- merge(sample_totals, unconj_share, by = "sample_id", all.x = TRUE)
  sample_totals[is.na(unconjugated_share), unconjugated_share := 0]

  # ---- Remove samples with ZERO signal across ALL bile acid features
  # (nothing to plot for them, in ANY plot type) - applies universally since
  # every section (7E-7J) goes through this one function. Toggleable via
  # exclude_zero_signal (default TRUE) so BOTH the filtered and unfiltered
  # version can be produced from the exact same code - see the commented-out
  # alternate calls below each active run_section...() call.
  # The removed samples are logged.
  if (exclude_zero_signal) {
    zero_signal_ids <- sample_totals[TIC == 0, sample_id]
    if (length(zero_signal_ids) > 0) {
      cat(sprintf("Removed %d sample(s) with zero signal across ALL bile acid features (applies to every plot)\n",
                  length(zero_signal_ids)))
      removed_log <- sample_totals[TIC == 0, .(sample_id, SampleTypeGroup, LifeStage, TIC)]
      fwrite(removed_log, "removed_zero_signal_samples.csv")
      cat("Saved -> removed_zero_signal_samples.csv (project root)\n")
    }
    sample_totals <- sample_totals[TIC != 0]
    group_share <- group_share[sample_id %in% sample_totals$sample_id]
  } else {
    cat("exclude_zero_signal = FALSE: zero-signal samples KEPT (no filtering, no exclusion log written)\n")
  }

  list(group_share = group_share, sample_totals = sample_totals, lifestage_order = lifestage_order)
}

# Produces the 3 sample-type plots (Blood/Feces/Urine) from a group-share
# table. Samples ordered by life stage block, then descending Unconjugated
# share within block. No colored strip - life stage shown as diagonal axis
# tick labels at each block's midpoint, with a dashed divider line.
plot_stacked_bar_by_group <- function(data_list, group_col, color_map, group_levels,
                                       out_dir, file_prefix, title_prefix, y_label,
                                       sort_key_col = "unconjugated_share",
                                       local_dominant_sort = FALSE) {
  group_share   <- data_list$group_share
  sample_totals <- data_list$sample_totals
  lifestage_order <- data_list$lifestage_order

  group_share[[group_col]] <- factor(group_share[[group_col]], levels = group_levels)

  for (grp in c("Blood", "Feces", "Urine")) {
    grp_totals <- sample_totals[SampleTypeGroup == grp]
    if (nrow(grp_totals) == 0) {
      cat(sprintf("No samples found for group '%s' - skipping.\n", grp))
      next
    }

    if (local_dominant_sort) {
      # Each life-stage block gets sorted by ITS OWN locally dominant class,
      # not one class fixed for the whole plot - a class dominant overall
      # (e.g. Glycine) can be near-zero for everyone within one specific
      # block (e.g. Infancy), which leaves that block's sort with no real
      # discriminating power and produces a misleading/arbitrary pattern.
      block_list <- vector("list", length(lifestage_order))
      names(block_list) <- as.character(lifestage_order)

      for (ls in lifestage_order) {
        ls_sample_ids <- grp_totals[LifeStage == ls, sample_id]
        if (length(ls_sample_ids) == 0) next

        ls_share <- group_share[SampleTypeGroup == grp & sample_id %in% ls_sample_ids]
        local_overall <- ls_share[, .(m = mean(group_share)), by = c(group_col)][order(-m)]
        local_dominant <- local_overall[[group_col]][1]

        cat(sprintf("  [%s / %s] locally dominant: %s (mean share = %.4f)\n",
                    grp, ls, local_dominant, local_overall$m[1]))

        local_vals <- ls_share[get(group_col) == local_dominant, .(sample_id, sort_val = group_share)]
        ls_block <- merge(grp_totals[LifeStage == ls], local_vals, by = "sample_id", all.x = TRUE)
        ls_block[is.na(sort_val), sort_val := 0]
        ls_block <- ls_block[order(-sort_val)]
        block_list[[as.character(ls)]] <- ls_block
      }
      sample_order <- rbindlist(block_list, use.names = TRUE, fill = TRUE)
      sample_order[, sample_index := .I]
    } else {
      # Life stage block first, then descending sort_key_col share within block
      sample_order <- grp_totals[order(LifeStage, -get(sort_key_col))]
      sample_order[, sample_index := .I]
    }

    grp_data <- merge(group_share[SampleTypeGroup == grp], sample_order[, .(sample_id, sample_index)],
                       by = "sample_id")

    ls_bounds <- sample_order[, .(min_idx = min(sample_index), max_idx = max(sample_index),
                                   mid_idx = mean(range(sample_index)),
                                   n_samples = .N), by = LifeStage]
    ls_bounds <- ls_bounds[order(min_idx)]
    divider_positions <- ls_bounds$max_idx[-nrow(ls_bounds)] + 0.5
    ls_bounds[, label_with_n := paste0(LifeStage, "\n(n=", n_samples, ")")]

    p <- ggplot(grp_data, aes(x = sample_index, y = group_share, fill = .data[[group_col]])) +
      geom_col(width = 1) +
      geom_vline(xintercept = divider_positions, linetype = "dashed", color = "grey50") +
      scale_fill_manual(values = color_map) +
      scale_x_continuous(breaks = ls_bounds$mid_idx, labels = ls_bounds$label_with_n) +
      scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
      labs(title = paste0(title_prefix, ": ", grp, " (n = ", nrow(sample_order), ")"),
           x = "Life Stage", y = y_label, fill = NULL) +
      theme_minimal() +
      theme(axis.text.x = element_text(angle = 45, hjust = 1),
            panel.grid = element_blank(),
            axis.line = element_line(color = "black"),
            axis.ticks = element_line(color = "black"))

    out_file <- file.path(out_dir, sprintf("%s_%s.pdf", file_prefix, grp))
    ggsave(out_file, p, width = 14, height = 7)
    cat("Saved ->", out_file, "\n")
  }
}

# =============================================================================
# SECTION 7N: Taurine vs Amino Acid per-sample plot, ALL samples, in the
#             heatmap palette (steel blue + muted terracotta)
#
# All samples together (no healthy / disease split; "missing value"
# HealthStatus samples are included). Colors: Amino Acid = steel blue #5B8DB8,
# Taurine = muted terracotta #C07B74.
#
# Glycine is left out because it is hard to tell BSH-driven from host-driven
# conjugation. Samples with zero Taurine + Amino Acid signal are removed and
# logged, not silently dropped; the two classes are renormalized to 100% per
# sample.
#
# INPUT:  merged_dataset_bileacid_features.csv, classification_lookup.csv
#
# OUTPUT: figure4c_sample_list.csv (the samples in the figure)
#         feature intensity plots/stacked_bar_tau_aminoacid_all_Feces.pdf
#         feature intensity plots/stacked_bar_tau_aminoacid_all_taurine_sorted_Feces.pdf
#         feature intensity plots/removed_blank_tau_aminoacid_all_samples.csv
# =============================================================================

run_section7n_tau_aminoacid_all_heatmap_colors <- function(exclude_zero_signal = TRUE) {
  OUT_DIR <- "feature intensity plots"
  dir.create(OUT_DIR, showWarnings = FALSE, recursive = TRUE)

  SELECTED_CLASSES <- c("Taurine Conjugates", "Amino Acid/Amine/Alcohol Conjugates")
  HEATMAP_TAU_AA_COLORS <- c("Taurine Conjugates"                  = "#C07B74",  # muted terracotta (heatmap red)
                             "Amino Acid/Amine/Alcohol Conjugates" = "#5B8DB8")  # steel blue (heatmap blue)

  suffix <- if (exclude_zero_signal) "" else "_with_zero_signal"
  title_note <- if (exclude_zero_signal) "" else ", including zero-signal samples"

  base <- compute_stacked_bar_data("conjugation_class", exclude_zero_signal = exclude_zero_signal)
  st <- base$sample_totals
  gs <- base$group_share[conjugation_class %in% SELECTED_CLASSES]
  cat(sprintf("\n[7N / all] %d samples (after zero-signal handling)\n", nrow(st)))

  # Remove + track samples with zero combined Taurine+Amino Acid signal
  raw_total_2 <- gs[, .(raw_total = sum(group_share)), by = sample_id]
  blank_samples <- c(raw_total_2[raw_total == 0, sample_id], setdiff(st$sample_id, gs$sample_id))
  cat(sprintf("[7N / all] zero Taurine+Amino Acid signal (removed from plot): %d of %d\n",
              length(blank_samples), nrow(st)))
  if (length(blank_samples) > 0) {
    fwrite(st[sample_id %in% blank_samples, .(sample_id, SampleTypeGroup, LifeStage)],
           file.path(OUT_DIR, sprintf("removed_blank_tau_aminoacid_all%s_samples.csv", suffix)))
  }
  gs <- gs[!sample_id %in% blank_samples]
  st <- st[!sample_id %in% blank_samples]

  # Renormalize within the 2 classes so they sum to 100%
  gs[, sample_total_2 := sum(group_share), by = sample_id]
  gs[, group_share := fifelse(sample_total_2 == 0, 0, group_share / sample_total_2)]
  gs[, sample_total_2 := NULL]

  # List of the samples drawn in the figure, one row per bar
  info <- fread("merged_dataset_bileacid_features.csv",
                select = c("shortened_filename", "USI", "ATTRIBUTE_DatasetAccession"))
  plotted <- merge(st[, .(sample_id, SampleTypeGroup, LifeStage)], info,
                   by.x = "sample_id", by.y = "shortened_filename")
  fwrite(plotted, sprintf("figure4c_sample_list%s.csv", suffix))
  cat(sprintf("Saved -> figure4c_sample_list%s.csv (%d samples)\n", suffix, nrow(plotted)))

  data_list <- list(group_share = gs, sample_totals = st, lifestage_order = base$lifestage_order)

  # Variant (a): local-dominant sort
  plot_stacked_bar_by_group(
    data_list, "conjugation_class", HEATMAP_TAU_AA_COLORS[SELECTED_CLASSES], SELECTED_CLASSES,
    OUT_DIR, sprintf("stacked_bar_tau_aminoacid_all%s", suffix),
    paste0("Taurine vs Amino Acid (all samples", title_note, ")"),
    "Proportion Within Taurine/Amino Acid (renormalized to 100%)",
    local_dominant_sort = TRUE
  )

  # Variant (b): fixed Taurine sort
  taurine_share <- gs[conjugation_class == "Taurine Conjugates", .(taurine_share = group_share), by = sample_id]
  data_list$sample_totals <- merge(data_list$sample_totals, taurine_share, by = "sample_id", all.x = TRUE)
  data_list$sample_totals[is.na(taurine_share), taurine_share := 0]
  plot_stacked_bar_by_group(
    data_list, "conjugation_class", HEATMAP_TAU_AA_COLORS[SELECTED_CLASSES], SELECTED_CLASSES,
    OUT_DIR, sprintf("stacked_bar_tau_aminoacid_all_taurine_sorted%s", suffix),
    paste0("Taurine vs Amino Acid, sorted by Taurine (all samples", title_note, ")"),
    "Proportion Within Taurine/Amino Acid (renormalized to 100%)",
    sort_key_col = "taurine_share"
  )
}

run_section7n_tau_aminoacid_all_heatmap_colors()
# run_section7n_tau_aminoacid_all_heatmap_colors(exclude_zero_signal = FALSE)  # uncomment for the unfiltered version (includes zero-signal samples)

