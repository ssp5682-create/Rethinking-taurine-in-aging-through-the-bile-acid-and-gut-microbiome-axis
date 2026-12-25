# ============================================================================
# PANEL A of the published figure: the two stacked evidence heatmaps (LEFT).
#
# >>> MANUAL STEPS AFTER THIS SCRIPT - NOT REPRODUCED BY RUNNING IT <<<
# The published figure was finished by hand in Illustrator. Running this script
# gives you the two heatmap sheets, not the panel as published. Added by hand:
#
#   1. BOXES around the aging-associated bile acids. This script only sets
#      those row labels in BOLD (scope == "aging" in ba_molecules.csv). The
#      rectangles drawn around them in the published figure were added by hand.
#   2. The two side labels, "Direct Binding Evidence" and "Functional
#      ligand-assay evidence". This script writes no panel titles at all.
#   3. Stacking, spacing and general position adjustment of the two sheets.
#
# Everything else - the grid, cell colours, row and column order, the counts in
# parentheses, the legend and the caption - comes from this script unchanged.
# ============================================================================

# ============================================================================
# Bile acid x receptor heatmap - RECTANGULAR
#
# The circular panel straightened out. Same data, same colours, same rules -
# the receptor rings become columns and the bile acids become rows.
# A filled cell = that bile acid has that receptor.
#
# CELL_COLOUR decides what the two hues mean:
#   "direction" (default) what the pairing DOES to the receptor, read from the
#               curated `direction` column: activates / inhibits /
#               context-dependent / unknown. Row labels go black with
#               aging in BOLD, so red and blue mean direction and nothing else.
#   "scope"     a cell takes its row's colour: aging vs aging-adjacent.
#   "alternate" the circle's scheme: hues alternate column by column purely to
#               separate neighbours, and carry NO meaning. Matches the ring
#               panel exactly, but then only the row labels are meaningful.
#   "flat"      one colour for every hit.
#
# Standalone - shares nothing with ba_receptor_circle.R, so you can run either
# on its own and edit one without touching the other.
#
# Needs: ggplot2 (>= 3.4) and, in the working directory:
#   ba_molecules.csv   molecule, label, scope   (ROW ORDER = top-to-bottom order)
#   ba_partners.csv    molecule, partner, partner_type, ...
#
#   setwd("<that folder>");  source("ba_receptor_heatmap.R")
#
# Writes ba_receptor_heatmap_binding.{pdf,png,svg} and
#        ba_receptor_heatmap_ligand.{pdf,png,svg}   (SPLIT_BY_EVIDENCE <- TRUE)
# or     ba_receptor_heatmap.{pdf,png,svg}            (SPLIT_BY_EVIDENCE <- FALSE)
# ============================================================================

## ----------------------------- TUNABLES ----------------------------------
FLIP       <- FALSE        # TRUE puts receptors on the rows and bile acids on the columns
DROP_NO_RECEPTOR <- TRUE   # leave out bile acids with no receptor (3-sucCA)

# Keep only true RECEPTORS. The non-receptor partners stay in ba_partners.csv
# (nothing is lost) but are filtered out here. FALSE puts TULP3 and the BK
# channel back on LCA, and PMCA and STING back on DCA: 15 columns -> 19.
RECEPTORS_ONLY <- TRUE
NON_RECEPTOR_TYPES <- c("sirtuin-interacting protein", "ion channel (beta1 subunit)",
                        "calcium pump", "signalling adaptor")

# ---- split by evidence type (added 15 Dec 2026) ---------------------------
# TRUE writes TWO figures from the same data, same colours, same rules:
#   ba_receptor_heatmap_binding.*  pairs whose source shows a PHYSICAL binding
#                                  experiment (crystal / cryo-EM, SPR, MST,
#                                  DSF / thermal shift, radioligand or
#                                  competitive displacement)
#   ba_receptor_heatmap_ligand.*   pairs whose source shows a LIGAND assay
#                                  (reporter, transactivation, EC50, IC50,
#                                  cAMP or Gs recruitment)
# FALSE writes the single combined ba_receptor_heatmap.* as before.
SPLIT_BY_EVIDENCE <- TRUE

# SHARED_COLUMNS gives BOTH panels the same receptor axis - the union of the
# receptors in either panel, in one order, with (0) marking a receptor that has
# no pair in that panel. The two figures then have identical width and
# identical column positions, so they stack one above the other as a single
# split figure. FALSE gives each panel only its own receptors (8 and 10), which
# suits a side-by-side arrangement but not a stacked one.
SHARED_COLUMNS <- TRUE

# Which panels carry the colour legend. For a stacked figure you usually want
# it once, on the lower panel: e.g. LEGEND_PANELS <- "ligand".
LEGEND_PANELS <- c("binding", "ligand")
PANELS <- list(binding = c("binds", "binds (weak)"), ligand = c("ligand"))

CELL_COLOUR <- "direction" # "direction" | "scope" | "alternate" | "flat"  (see header)
SHOW_LEGEND <- TRUE
# Levels that still colour cells but are kept OUT of the legend box. Empty
# cells read as empty without being named; say it in the written legend.
LEGEND_OMIT <- "no receptor reported"
SHOW_COUNTS <- TRUE        # append "(n)" to each receptor name
COL_ANGLE   <- 45          # rotation of the receptor names along the top
ROW_SIZE    <- 2.9         # text size, bile acid names
COL_SIZE    <- 2.7         # text size, receptor names
CELL_GAP    <- 0.94        # <1 leaves a hairline between cells
# ---- cell geometry (15 Dec 2026) -----------------------------------------
# FIXED_CELL makes every cell exactly CELL_W x CELL_H inches in BOTH panels, so
# the two figures read as one heatmap that has been split rather than two
# unrelated plots. The canvas then follows the grid instead of being fixed.
# These two numbers are the MEASURED cell size of the ORIGINAL COMBINED figure
# (27 bile acids x 15 receptors drawn at 7.5 x 8.5 in). Anchoring on the
# combined figure keeps the cells the size they were before the split; with the
# shared 15-column axis each panel then comes out 7.50 in wide, exactly as the
# combined figure was. Anchoring instead on one of the split panels inflates
# them, because that panel has fewer rows on the same canvas.
FIXED_CELL <- TRUE
CELL_W <- 0.4067           # inches per receptor column
CELL_H <- 0.2489           # inches per bile acid row
W <- 7.5; H <- 8.5         # fallback canvas when FIXED_CELL is FALSE

# -- identical to the circular script -----------------------------------------
TERRA  <- "#A8452B"        # aging names; filled cells in odd columns
BLUE   <- "#2E5C7A"        # aging-adjacent names; filled cells in even columns
EMPTY  <- "#F7F5F3"        # empty cell - keep light
BORDER <- "#A89F97"        # cell outline
FILL_ALPHA <- 0.78         # opacity of filled cells: 1 = solid, lower = more see-through
FLAT   <- "#A8452B"        # cell colour when CELL_COLOUR = "flat"
ACTCOL <- "#A8452B"        # activates  (agonist)
INHCOL <- "#2E5C7A"        # inhibits   (antagonist / inverse agonist)
CTXCOL <- "#8A6E4B"        # both directions reported
NSTCOL <- "#B7B0A9"        # direction unknown - source does not establish it
INK    <- "black"          # receptor names
## --------------------------------------------------------------------------

suppressPackageStartupMessages(library(ggplot2))
if (.Platform$OS.type == "windows")
  try(grDevices::windowsFonts(Arial = grDevices::windowsFont("Arial")), silent = TRUE)
if (utils::packageVersion("ggplot2") < "3.4.0")
  stop("ggplot2 >= 3.4 needed. Run: install.packages(\"ggplot2\")")
FONT <- "Arial"

mols_all <- read.csv("ba_molecules.csv", stringsAsFactors = FALSE)
prs_all  <- read.csv("ba_partners.csv",  stringsAsFactors = FALSE)

# ---------------------------------------------------------------------------
# One panel = one figure. Everything below is exactly the previous pipeline;
# the only new thing is that `prs` arrives pre-filtered by evidence type and
# the output file carries a suffix.
# ---------------------------------------------------------------------------
build_panel <- function(prs, mols, suffix, left_in = NA, draw = TRUE) {
  SHOW_LEGEND <- SHOW_LEGEND && (suffix == "" || suffix %in% LEGEND_PANELS)
  if (RECEPTORS_ONLY) {
    cut  <- prs$partner_type %in% NON_RECEPTOR_TYPES
    gone <- unique(prs$partner[cut])
    prs  <- prs[!cut, ]
    if (length(gone)) cat("not receptors, left out: ", paste(gone, collapse = ", "), "\n", sep = "")
  }

  dropped <- if (DROP_NO_RECEPTOR) setdiff(mols$molecule, prs$molecule) else character(0)
  if (length(dropped))
    cat("  (", suffix, ") no pair in this panel: ", paste(dropped, collapse = ", "), "\n", sep = "")
  mols    <- mols[!mols$molecule %in% dropped, ]
  prs     <- prs[prs$molecule %in% mols$molecule, ]

  # -- axis orders: most common receptor first, as the innermost ring ----------
  cnt <- table(prs$partner)
  if (SHARED_COLUMNS && exists("REC_ORDER")) {
    recs <- REC_ORDER                       # same axis in every panel
    n    <- as.integer(cnt[recs]); n[is.na(n)] <- 0L
  } else {
    recs <- names(cnt)[order(-as.integer(cnt), names(cnt))]
    n    <- as.integer(cnt[recs])
  }
  reclab <- if (SHOW_COUNTS) paste0(recs, " (", n, ")") else recs

  # -- full grid, so empty cells are drawn too ---------------------------------
  grid <- expand.grid(molecule = mols$molecule, partner = recs,
                      stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
  grid$present <- paste(grid$molecule, grid$partner) %in% paste(prs$molecule, prs$partner)

  # -- what the fill means -----------------------------------------------------
  sc  <- setNames(mols$scope, mols$molecule)[grid$molecule]
  idx <- match(grid$partner, recs)
  soft <- function(x) grDevices::adjustcolor(x, alpha.f = FILL_ALPHA)

  if (CELL_COLOUR == "direction") {
    if (!"direction" %in% names(prs))
      stop("ba_partners.csv has no `direction` column - use CELL_COLOUR = \"scope\"")
    dir <- prs$direction[match(paste(grid$molecule, grid$partner),
                               paste(prs$molecule, prs$partner))]
    grid$key <- ifelse(is.na(dir), "no receptor reported", dir)
    KEYCOL <- c("activates" = soft(ACTCOL), "inhibits" = soft(INHCOL),
                "context-dependent" = soft(CTXCOL), "unknown" = soft(NSTCOL),
                "no receptor reported" = EMPTY)
    KEYCOL <- KEYCOL[names(KEYCOL) %in% unique(grid$key)]
    grid$key <- factor(grid$key, levels = names(KEYCOL))
  } else if (CELL_COLOUR == "scope") {
    grid$key <- ifelse(!grid$present, "no receptor reported",
                       ifelse(sc == "aging", "aging", "aging-adjacent"))
    KEYCOL <- c("aging" = soft(TERRA), "aging-adjacent" = soft(BLUE),
                "no receptor reported" = EMPTY)
    grid$key <- factor(grid$key, levels = names(KEYCOL))
  } else if (CELL_COLOUR == "flat") {
    grid$key <- factor(ifelse(grid$present, "receptor reported", "no receptor reported"),
                       levels = c("receptor reported", "no receptor reported"))
    KEYCOL <- c("receptor reported" = soft(FLAT), "no receptor reported" = EMPTY)
  } else {
    # alternate: hues carry no meaning, so there is nothing truthful to put in a
    # cell legend. The row labels stay terracotta = aging, blue = aging-adjacent.
    hue <- ifelse(idx %% 2 == 1, TERRA, BLUE)
    grid$key <- ifelse(grid$present, soft(hue), EMPTY)
    KEYCOL <- NULL
  }

  # bile acids read top-to-bottom in file order
  grid$molecule <- factor(grid$molecule, levels = rev(mols$molecule))
  grid$partner  <- factor(grid$partner,  levels = recs)

  lab     <- setNames(mols$label, mols$molecule)
  scope   <- setNames(mols$scope, mols$molecule)
  lv      <- levels(grid$molecule)
  rowlab  <- lab[lv]
  # When cells carry direction, take red/blue OFF the labels so the two hues have
  # exactly one meaning in the figure. Aging stays marked, by weight instead.
  rowcol  <- if (CELL_COLOUR == "direction") rep(INK, length(lv)) else
             ifelse(scope[lv] == "aging", TERRA, BLUE)
  rowface <- ifelse(scope[lv] == "aging", "bold", "plain")

  xvar <- if (FLIP) "molecule" else "partner"
  yvar <- if (FLIP) "partner"  else "molecule"

  p <- ggplot(grid, aes(.data[[xvar]], .data[[yvar]], fill = key)) +
    geom_tile(colour = BORDER, linewidth = 0.35,
              width = CELL_GAP, height = CELL_GAP) +
    (if (is.null(KEYCOL)) scale_fill_identity()
     else scale_fill_manual(values = KEYCOL,
                            breaks = setdiff(names(KEYCOL), LEGEND_OMIT),
                            name = NULL, drop = FALSE)) +
    scale_x_discrete(position = "top",
                     labels = if (FLIP) lab[levels(grid$molecule)] else reclab) +
    scale_y_discrete(labels = if (FLIP) reclab else rowlab) +
    coord_equal(expand = FALSE, clip = "off") +
    labs(x = NULL, y = NULL) +
    theme_minimal(base_family = FONT) +
    theme(panel.grid = element_blank(),
          axis.text.x = element_text(angle = COL_ANGLE, hjust = 0, vjust = 0,
                                     size = COL_SIZE * 2.8, colour = INK),
          axis.text.y = element_text(size = ROW_SIZE * 2.8,
                                     colour = if (FLIP) INK else rowcol,
                                     face   = if (FLIP) "plain" else rowface,
                                     hjust = 1),
          axis.ticks = element_blank(),
          plot.background  = element_rect(fill = "white", colour = NA),
          panel.background = element_rect(fill = "white", colour = NA),
          plot.margin = margin(18, 26, 10, 10),
          legend.position = if (SHOW_LEGEND && !is.null(KEYCOL)) "bottom" else "none",
          legend.direction = "horizontal",
          legend.key.size = grid::unit(10, "pt"),
          legend.text = element_text(size = COL_SIZE * 2.7, colour = INK),
          legend.margin = margin(t = 10))

  # Braces keep `else` on the same line as the closing `}`, so this block also
  # survives being pasted into the console line by line, not just source()d.
  CAP <- NULL
  if (is.null(KEYCOL)) {
    CAP <- paste("cell colours alternate by column for legibility only;",
                 "names: terracotta = aging, blue = aging-adjacent")
  } else if (CELL_COLOUR == "direction") {
    CAP <- "bold name = aging-associated bile acid"
  }
  if (!is.null(CAP))
    p <- p + labs(caption = CAP) +
             theme(plot.caption = element_text(size = COL_SIZE * 2.6, colour = INK,
                                               hjust = 0, margin = margin(t = 12)))

  # -- save: PDF (vector), PNG (raster), SVG (vector, editable in Illustrator) --
  # Each reports FAILED instead of silently leaving a stale file in place.
  save_one <- function(file, plot, w, h) {
    tryCatch({
      if (grepl("\\.pdf$", file)) {
        if (capabilities("cairo")) grDevices::cairo_pdf(file, width = w, height = h)
        else                       grDevices::pdf(file, width = w, height = h)
      } else if (grepl("\\.svg$", file)) {
        # svglite keeps text as real text and handles fonts best; cairo svg is the fallback
        if (requireNamespace("svglite", quietly = TRUE)) {
          svglite::svglite(file, width = w, height = h)
        } else if (capabilities("cairo")) {
          grDevices::svg(file, width = w, height = h)
        } else {
          stop("no SVG device available - run install.packages(\"svglite\")")
        }
      } else if (requireNamespace("ragg", quietly = TRUE)) {
        ragg::agg_png(file, width = w, height = h, units = "in", res = 400)
      } else {
        png(file, width = w, height = h, units = "in", res = 300,
            type = if (capabilities("cairo")) "cairo"
                   else if (.Platform$OS.type == "windows") "windows" else "Xlib")
      }
      if (inherits(plot, "gtable")) { grid::grid.newpage(); grid::grid.draw(plot) }
    else                            print(plot)
    dev.off(); TRUE
    }, error = function(e) {
      message(file, " FAILED (is it open in a viewer?): ", conditionMessage(e)); FALSE })
  }

  # ---- one cell geometry across both panels ------------------------------
  # Force the plotting panel to an absolute size, then let the canvas be that
  # plus the fixed furniture (axis labels, legend, caption). Converting the
  # panel's null unit yields 0, so summing the widths gives the non-panel total.
  obj <- p
  if (FIXED_CELL) {
    gg   <- ggplot2::ggplotGrob(p)
    ix   <- which(gg$layout$name == "panel")
    fixW <- sum(grid::convertWidth( gg$widths,  "in", valueOnly = TRUE))
    fixH <- sum(grid::convertHeight(gg$heights, "in", valueOnly = TRUE))
    panW <- length(recs) * CELL_W
    panH <- nrow(mols)   * CELL_H
    # Pad the axis column so every panel reserves the same width left of the
    # panel. Without this the longest row label differs between panels and the
    # columns do not line up when the figures are stacked.
    if (is.finite(left_in)) {
      il  <- gg$layout$l[ix]
      gg$widths[il - 1] <- gg$widths[il - 1] + grid::unit(left_in - fixW, "in")
      fixW <- left_in
    }
    gg$widths[ gg$layout$l[ix]] <- grid::unit(panW, "in")
    gg$heights[gg$layout$t[ix]] <- grid::unit(panH, "in")
    W <- fixW + panW; H <- fixH + panH
    obj <- gg
    if (!draw) return(invisible(fixW))     # measure pass
  }
  if (!draw) return(invisible(NA_real_))
  stem   <- if (nzchar(suffix)) paste0("ba_receptor_heatmap_", suffix) else "ba_receptor_heatmap"
    ok_pdf <- save_one(paste0(stem, ".pdf"), obj, W, H)
    ok_png <- save_one(paste0(stem, ".png"), obj, W, H)
    ok_svg <- save_one(paste0(stem, ".svg"), obj, W, H)
    cat(sprintf("%-27s %2d bile acids x %2d receptors, %2d cells | cell %.3f x %.3f in | canvas %.2f x %.2f in | pdf=%s png=%s svg=%s\n",
                stem, nrow(mols), length(recs), sum(grid$present), CELL_W, CELL_H,
                W, H, ok_pdf, ok_png, ok_svg))
    invisible(TRUE)


}

# One receptor order for every panel: union of both panels, commonest first,
# counted across the whole kept set so the order never depends on the split.
if (SHARED_COLUMNS) {
  .p <- prs_all
  if (RECEPTORS_ONLY) .p <- .p[!.p$partner_type %in% NON_RECEPTOR_TYPES, ]
  if (SPLIT_BY_EVIDENCE) .p <- .p[.p$evidence %in% unlist(PANELS), ]
  .c <- table(.p$partner)
  REC_ORDER <- names(.c)[order(-as.integer(.c), names(.c))]
  cat("shared receptor axis: ", length(REC_ORDER), " columns\n", sep = "")
}

if (SPLIT_BY_EVIDENCE) {
  subs <- list()
  for (nm in names(PANELS)) {
    sub <- prs_all[prs_all$evidence %in% PANELS[[nm]], ]
    if (!nrow(sub)) { message("panel '", nm, "' has no pairs - skipped"); next }
    subs[[nm]] <- sub
  }
  # Measure pass: how much width does each panel need left of the plotting
  # area? Draw every panel with the largest, so the columns align exactly.
  LEFT <- NA
  if (FIXED_CELL && SHARED_COLUMNS) {
    need <- vapply(names(subs),
                   function(nm) build_panel(subs[[nm]], mols_all, nm, draw = FALSE), 0)
    LEFT <- max(need, na.rm = TRUE)
    cat(sprintf("shared left margin: %.3f in\n", LEFT))
  }
  for (nm in names(subs)) build_panel(subs[[nm]], mols_all, nm, left_in = LEFT)
  left <- setdiff(unique(prs_all$evidence), unlist(PANELS))
  if (length(left))
    message("evidence values in no panel: ", paste(left, collapse = ", "))
} else {
  build_panel(prs_all, mols_all, "")
}

cat("\nbile acids with no pair in ANY panel: ",
    { z <- setdiff(mols_all$molecule, prs_all$molecule)
      if (length(z)) paste(z, collapse = ", ") else "none" }, "\n", sep = "")
