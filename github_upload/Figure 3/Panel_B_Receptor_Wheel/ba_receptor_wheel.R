# =====================================================================
# PANEL B of the published figure: the receptor wheel (RIGHT).
#
# >>> MANUAL STEPS AFTER THIS SCRIPT - NOT REPRODUCED BY RUNNING IT <<<
# The published figure was finished by hand in Illustrator. Running this script
# gives you the wheel's geometry and text, not the panel as published. Added
# by hand:
#
#   1. ICONS. This script leaves the icon ring EMPTY, marking one slot per GO
#      term with a faint grey outline (ICON_GUIDES). Every icon in the
#      published figure was drawn and placed by hand. The automatic icons/
#      placement documented below exists and works, but was NOT used for the
#      published figure.
#   2. LABEL WORDING. Most GO-term labels in the published figure are exactly
#      fun_label_short from rec_wheel_functions.csv (the GO exact synonym, or
#      the GO name where no shorter synonym exists). A few were reworded by
#      hand in the published figure, so its wording can differ slightly from
#      the CSV. The CSV records the GO-derived label, not the hand edit.
#   3. Spacing and position adjustments of individual labels around the ring.
#
# Everything else - ring radii, wedge angles, colours, the GO-term text and
# its shortened synonyms, the direction band and the legends - comes from this
# script unchanged.
# =====================================================================

# =====================================================================
# RECEPTOR WHEEL  -  bile-acid receptors by family and directional function
#
#   hub      "Bile acid receptors"
#   ring 1   receptor name, set RADIALLY inside its own wedge, fill = family
#   ring 2   EMPTY icon ring - one slot per GO term (faint guide outlines);
#            icons are added by hand, or automatically from an icons/ folder
#   ring 3   GO biological-process terms (IDA only), white tiles, black text
#   ring 4   thin outer band coloured by direction (red = up, blue = down),
#            kept outside so colour never sits behind the text
#   dividers one radial line per receptor, carried from the hub out through
#            every ring
#
# WEDGE WIDTH IS NOT EQUAL. Each receptor's wedge is allocated in proportion
# to how much text it carries, with a floor, so sparse receptors stay narrow
# and crowded ones get room. Tiles within a wedge are likewise allocated in
# proportion to their line count.
#
# Needs only ggplot2 (>= 3.4). svglite and ragg are optional and improve the
# SVG and PNG output.
#
#   setwd("<folder with the two CSVs>"); source("ba_receptor_wheel.R")
#
# Inputs : rec_wheel_receptors.csv, rec_wheel_functions.csv
# Outputs: receptor_wheel.pdf / .png / .svg, icon_slots.csv
#
# ICONS (optional): put one PNG per GO term in a folder called icons/, named
# by GO id with ":" replaced by "_" (e.g. icons/GO_0008284.png). Each is
# placed upright, centred in its slot, scaled to fit. Needs the 'png'
# package. icon_slots.csv lists every slot with its GO id, centre (x, y),
# angle and the largest icon that fits, in inches.
# =====================================================================

suppressPackageStartupMessages(library(ggplot2))

# ------------------------------ TUNABLES -----------------------------
FONT        <- "Arial"
SZ_PT       <- 10        # ONE size for everything...
SZ_TIGHT_PT <- 8         # ...except the outer tiles of the crowded receptors
TIGHT       <- c("FXR", "PPARa", "PPARg", "MRGPRE")   # unused since equal tiles
GO_PT       <- 8         # ALL GO-term labels (equal tiles, 14 Dec 2026)

R_HUB       <- 1.05      # white centre (fixed, never derived)
FUN_DEPTH   <- 1.975     # radial depth of the GO-term ring (halved 14 Dec 2026; was 3.95)
PAD         <- 0.16      # gap between a tile edge and its text
TILE_GAP    <- 0.26      # degrees trimmed off each function tile
MIN_ANG     <- 11.0      # floor on a receptor's wedge, degrees
MAX_ANG     <- 40.0      # cap, but never below what the tile text actually needs
ARC_USE     <- 0.86      # fraction of a tile's arc the text may occupy
R2_FLOOR    <- 3.40      # keeps the inner band from going hollow
START_ANGLE <- 90        # first wedge begins here, running clockwise

# ---- rings added 14 Dec 2026 ----------------------------------------
REC_DEPTH   <- 1.55      # receptor ring: measured MRGPRX4 at regular 10 pt (1.22) + 2 x PAD
TEXT_R_MIN  <- 6.475     # the GO-term ring starts at least here (unchanged position)
COL_DEPTH   <- 0.40      # radial depth of the outer direction ring
ICON_GUIDES <- TRUE      # faint outline per icon slot; FALSE = fully empty ring
GUIDE       <- "#C8C8C8"
TEXTFILL    <- "#FFFFFF"
ICON_DIR    <- "icons"
ICON_FILL   <- 0.80      # icon side as a fraction of its slot

# ---- colour ----------------------------------------------------------
# Outer ring (direction): soft red (up) vs soft blue (down). Inner ring (family):
# four cream tones (nuclear = lightest cream, 9 receptors).
# These are light TINTS rather than saturated colours at reduced alpha - the
# same soft look, but the black text keeps full contrast and PDF/SVG export
# stays flat-filled with no transparency group.
UPCOL    <- "#BB6E5A"   # heatmap red (#A8452B) at 78% opacity (matches heatmap FILL_ALPHA)
DOWNCOL  <- "#5C8097"   # heatmap blue (#2E5C7A) at 78% opacity (matches heatmap FILL_ALPHA)
NODIRCOL <- "#E2DEDA"
EMPTY    <- "#FAF9F8"
BORDER   <- "#000000"    # tile outline
DIVIDER  <- "#000000"    # radial separator
LW_DIV   <- 0.30         # mm; thinner than before, and black
LW_TILE  <- 0.15

CLASS_FILL <- c(
  "nuclear hormone receptor"             = "#F6F0E0",   # lightest cream (9, dominant)
  "GPCR, rhodopsin-like"                 = "#EDE3CC",   # second-lightest cream
  "aryl hydrocarbon receptor (bHLH-PAS)" = "#D5BF96",   # darkest tan
  "ephrin receptor tyrosine kinase"      = "#D5BF96")   # darkest tan

# Text metrics, in DATA UNITS per point of font size. RE-MEASURED 9 Dec 2026
# from the renderer at this figure size. The previous CHAR_W (0.0115)
# under-measured by ~4%, which is what pushed the long right-hand labels past
# the outer ring; the previous LINE_H (0.0353) over-measured by ~36%, wasting
# arc on every tile. If labels overflow or sit too small when you run this,
# nudge TEXT_FIT - it scales all three together.
TEXT_FIT    <- 1.00
CHAR_W      <- 0.0122 * TEXT_FIT
CHAR_W_B    <- 0.0190 * TEXT_FIT
LINE_H      <- 0.0262 * TEXT_FIT

# The text metrics above are in data units per point, so they only hold at
# one physical scale: 1.777 data units per inch (the preview's scale,
# measured 14 Dec 2026 when this script was first actually run). Figure
# width and height are derived from it once L is known, so text keeps the
# same size relative to the wheel whatever the wheel's radius.
UNITS_PER_IN <- 1.777
SHOW_LEGEND <- TRUE
# ---------------------------------------------------------------------

mm <- function(pt) pt / .pt          # ggplot sizes are mm; .pt converts

recs <- read.csv("rec_wheel_receptors.csv", stringsAsFactors = FALSE, encoding = "UTF-8")
funs <- read.csv("rec_wheel_functions.csv", stringsAsFactors = FALSE, encoding = "UTF-8")
recs$rec_class <- trimws(recs$rec_class)
stopifnot(all(c("fun_label", "direction") %in% names(funs)))

rad <- function(d) d * pi / 180
PX  <- function(r, a) r * cos(rad(a))
PY  <- function(r, a) r * sin(rad(a))

# ---- capitalisation --------------------------------------------------
# GO writes term names in lower case but already gets internal case right
# (RNA polymerase II, DNA-templated, MAPK, T cell, miRNA). So capitalise the
# first character only, and only when the first word is not itself a
# case-sensitive token.
KEEP_LOWER <- c("miRNA","mRNA","mTOR","tRNA","rRNA","siRNA","cAMP","cGMP","pH")
sentence <- function(s) {
  if (is.na(s) || !nzchar(s)) return(s)
  first <- strsplit(s, " ", fixed = TRUE)[[1]][1]
  if (first %in% KEEP_LOWER) return(s)
  if (grepl("^[A-Z]", first)) return(s)
  paste0(toupper(substr(s, 1, 1)), substr(s, 2, nchar(s)))
}

# Receptor display names: Greek letters where that is the correct form.
# Delete these three lines if you would rather keep plain PPARa / PPARg / RORgt.
# Written as \u escapes so they survive a non-UTF-8 R locale.
RECNAME <- c("PPARa" = "PPAR\u03b1", "PPARg" = "PPAR\u03b3", "RORgt" = "ROR\u03b3t")
disp_name <- function(k) if (k %in% names(RECNAME)) RECNAME[[k]] else k

# ---------------------------------------------------------------------
# Plan the layout. Font size is fixed, so the number of LINES per tile is
# fixed by the band's radial depth, and the arc each tile needs is fixed too.
# The only free variable is the radius at which that arc is measured, so R2 is
# SOLVED FOR rather than guessed.
# ---------------------------------------------------------------------
avail_rad <- FUN_DEPTH - 2 * PAD

WRAP_SAFETY <- 0.95      # wrap a little short: capitals run wider than average

# Greedy wrap that may break AFTER a hyphen ("cyclase-" / "activating"),
# needed since the text ring was halved: some hyphenated words are longer
# than the ring is deep. Same algorithm as the Python preview, line for line.
wrap_tile <- function(label, size_pt) {
  chars <- max(6, floor(WRAP_SAFETY * avail_rad / (size_pt * CHAR_W)))
  txt <- character(0); ends <- logical(0)
  for (w in strsplit(label, " ", fixed = TRUE)[[1]]) {
    if (!nzchar(w)) next
    parts <- strsplit(w, "-", fixed = TRUE)[[1]]
    if (endsWith(w, "-")) parts <- c(parts, "")
    n <- length(parts)
    for (i in seq_len(n)) {
      txt  <- c(txt, if (i < n) paste0(parts[i], "-") else parts[i])
      ends <- c(ends, i == n)
    }
  }
  lines <- character(0); cur <- ""; prev_end <- TRUE
  for (j in seq_along(txt)) {
    sep <- if (nzchar(cur) && prev_end) " " else ""
    if (nzchar(cur) && nchar(cur) + nchar(sep) + nchar(txt[j]) > chars) {
      lines <- c(lines, cur); cur <- txt[j]
    } else {
      cur <- paste0(cur, sep, txt[j])
    }
    prev_end <- ends[j]
  }
  if (nzchar(cur)) lines <- c(lines, cur)
  if (length(lines) == 0) label else lines
}

plan <- list()
arc_total <- 0
for (i in seq_len(nrow(recs))) {
  k    <- recs$receptor[i]
  size <- GO_PT
  fs   <- funs[funs$receptor == k, , drop = FALSE]
  tiles <- list()
  if (nrow(fs) > 0) {
    for (j in seq_len(nrow(fs))) {
      # display label: GO's shortest EXACT synonym where one is meaningfully
      # shorter (column fun_label_short; the synonym used is in short_source),
      # otherwise the GO term name itself
      lab0 <- if ("fun_label_short" %in% names(fs) && nzchar(fs$fun_label_short[j]))
                fs$fun_label_short[j] else fs$fun_label[j]
      lines <- wrap_tile(sentence(lab0), size)
      tiles[[j]] <- list(row = fs[j, ], lines = lines, size = size,
                         arc = length(lines) * size * LINE_H / ARC_USE)
    }
  }
  name_arc <- SZ_PT * LINE_H * 1.25     # the name is radial: one line of arc
  arc <- max(c(sum(vapply(tiles, function(tl) tl$arc, 0)), name_arc))
  plan[[k]] <- list(tiles = tiles, arc = arc, size = size)
  arc_total <- arc_total + arc
}

n_tiles  <- nrow(funs)
gap_deg  <- 2 * TILE_GAP * n_tiles
use_frac <- max(0.55, (360 - gap_deg) / 360)
# Solve for the radius where the TEXT ring starts (that is where its arc is
# needed); the receptor ring edge sits ICON_DEPTH inside it, floored.
R_TEXT  <- max(arc_total / (2 * pi * use_frac), TEXT_R_MIN)
R1      <- R_HUB + REC_DEPTH     # receptor ring edge (shrunk 14 Dec 2026)
ICON_DEPTH <- R_TEXT - R1        # the empty icon ring takes all freed radius
R_ALLOC <- R_TEXT
R2 <- R1 + ICON_DEPTH    # icon ring   R1..R2
R3 <- R2 + FUN_DEPTH     # text ring   R2..R3
R4 <- R3 + COL_DEPTH     # colour ring R3..R4
L  <- R4 + 1.3
FIG_W <- 2 * L / UNITS_PER_IN            # inches
FIG_H <- (2 * L + 4.6) / UNITS_PER_IN     # inches (legend sits below)

# Allocate angle. Each wedge has a HARD lower bound - the arc its own text
# needs - so MAX_ANG can squeeze a wide wedge but never into overflow.
ks   <- recs$receptor
hard <- vapply(ks, function(k) plan[[k]]$arc / R_ALLOC * 180 / pi, 0)
need <- pmax(MIN_ANG, hard)
ang  <- need
fixed <- rep(NA_real_, length(ks)); names(fixed) <- ks
for (it in 1:40) {
  free <- is.na(fixed)
  if (!any(free)) break
  budget <- 360 - sum(fixed[!free])
  tot    <- sum(need[free])
  if (tot <= 0) break
  prop <- need * 0
  prop[free] <- need[free] * budget / tot
  newly <- FALSE
  for (j in which(free)) {
    cap <- max(MAX_ANG, hard[[j]])
    lo  <- max(MIN_ANG, hard[[j]])
    if (prop[[j]] > cap)      { fixed[[j]] <- cap; newly <- TRUE }
    if (is.na(fixed[[j]]) && prop[[j]] < lo) { fixed[[j]] <- lo; newly <- TRUE }
  }
  ang[free & is.na(fixed)] <- prop[free & is.na(fixed)]
  ang[!is.na(fixed)] <- fixed[!is.na(fixed)]
  if (!newly) break
}
ang <- ang * 360 / sum(ang)
# EVEN (14 Dec 2026): every GO term gets the same angle, overriding the
# text-driven allocation above; a receptor's wedge = its number of terms.
nt  <- vapply(ks, function(k) max(1, length(plan[[k]]$tiles)), 0)
ang <- 360 * nt / sum(nt)

# ---------------------------------------------------------------------
# Build the geometry
# ---------------------------------------------------------------------
band_df <- function(ri, ro, a0, a1, id, fill, line = BORDER, lw = LW_TILE) {
  f <- seq(a0, a1, length.out = 29)
  data.frame(group = id, fill = fill, line = line, lw = lw,
             x = c(PX(ri, f), PX(ro, rev(f))),
             y = c(PY(ri, f), PY(ro, rev(f))), stringsAsFactors = FALSE)
}

polys  <- list(); labs <- list(); divs <- list(); slots <- list()
gid <- 0
a_cur <- START_ANGLE
edges <- numeric(0)

for (i in seq_len(nrow(recs))) {
  k  <- recs$receptor[i]
  w  <- ang[[i]]
  a1 <- a_cur; a0 <- a_cur - w
  edges <- c(edges, a1)
  a_cur <- a0
  am   <- (a0 + a1) / 2
  flip <- cos(rad(am)) < 0

  # band 1: receptor wedge, name centred and set RADIALLY.
  # Radial beats tangential here: a tangential name forces a wide wedge for a
  # long one-word name (MRGPRX4 needs ~34 deg at 10pt), which is the opposite
  # of giving the crowded receptors more room.
  gid <- gid + 1
  fillc <- unname(CLASS_FILL[recs$rec_class[i]])
  if (length(fillc) == 0 || is.na(fillc)) fillc <- "#E0DCD8"
  polys[[length(polys) + 1]] <- band_df(R_HUB, R1, a0, a1, gid, fillc)
  # anchored toward the OUTER edge of the ring, where a narrow wedge is widest
  rmid <- max((R_HUB + R1) / 2, R1 - PAD - nchar(disp_name(k)) * SZ_PT * CHAR_W / 2)
  labs[[length(labs) + 1]] <- data.frame(
    x = PX(rmid, am), y = PY(rmid, am), lab = disp_name(k),
    angle = if (flip) am + 180 else am, hjust = 0.5, vjust = 0.5,
    size = mm(SZ_PT), bold = FALSE, stringsAsFactors = FALSE)   # regular weight

  tiles <- plan[[k]]$tiles
  if (length(tiles) == 0) {
    gid <- gid + 1
    polys[[length(polys) + 1]] <- band_df(R2, R4, a0, a1, gid, EMPTY)
    next
  }

  # band 2: each tile gets angle in proportion to its line count
  arc_sum <- sum(vapply(tiles, function(tl) tl$arc, 0))
  t_cur <- a1
  for (tl in tiles) {
    share <- w / length(tiles)          # equal angle per term
    u1 <- t_cur; u0 <- t_cur - share
    t_cur <- u0
    g  <- min(TILE_GAP, share * 0.18)
    v0 <- u0 + g; v1 <- u1 - g
    d  <- tl$row$direction
    fillc <- if (identical(d, "UP")) UPCOL else if (identical(d, "DOWN")) DOWNCOL else NODIRCOL
    # icon slot and text tile share one boundary between terms (no gap: with
    # a white fill a gap reads as a double line); the colour ring keeps its
    # gaps, which is what separates neighbouring colours.
    if (ICON_GUIDES) {
      gid <- gid + 1
      polys[[length(polys) + 1]] <- band_df(R1, R2, u0, u1, gid, NA, GUIDE, 0.12)
    }
    gid <- gid + 1
    polys[[length(polys) + 1]] <- band_df(R2, R3, u0, u1, gid, TEXTFILL)
    gid <- gid + 1
    polys[[length(polys) + 1]] <- band_df(R3, R4, v0, v1, gid, fillc)
    tm <- (v0 + v1) / 2
    rm_ <- (R1 + R2) / 2
    slots[[length(slots) + 1]] <- data.frame(
      receptor = k, go_id = tl$row$go_id, fun_label = tl$row$fun_label,
      direction = d, angle_start = round(u0, 3), angle_end = round(u1, 3),
      angle_mid = round(tm, 3), r_inner = round(R1, 3), r_outer = round(R2, 3),
      x = round(PX(rm_, tm), 4), y = round(PY(rm_, tm), 4),
      slot_width = round(rad(u1 - u0) * rm_, 3), slot_depth = ICON_DEPTH,
      stringsAsFactors = FALSE)
    # block sits flush against the INNER edge with its lines centred on each
    # other: centre the label at inner edge + half the longest line, hjust 0.5.
    # On the left half it is turned 180 deg to read upright; the centre radius
    # is the same, so it still sits against the inner edge.
    rr <- R2 + PAD + max(nchar(tl$lines)) * tl$size * CHAR_W / 2
    labs[[length(labs) + 1]] <- data.frame(
      x = PX(rr, tm), y = PY(rr, tm), lab = paste(tl$lines, collapse = "\n"),
      angle = if (flip) tm + 180 else tm, hjust = 0.5, vjust = 0.5,
      size = mm(tl$size), bold = FALSE, stringsAsFactors = FALSE)
  }
}

poly_df <- do.call(rbind, polys)
lab_df  <- do.call(rbind, labs)

# radial dividers + the two ring outlines
for (a in edges) {
  divs[[length(divs) + 1]] <- data.frame(
    grp = paste0("d", a), x = c(PX(R_HUB, a), PX(R4, a)),
    y = c(PY(R_HUB, a), PY(R4, a)), stringsAsFactors = FALSE)
}
circ <- function(r, id) {
  th <- seq(0, 360, length.out = 401)
  data.frame(grp = id, x = PX(r, th), y = PY(r, th), stringsAsFactors = FALSE)
}
divs[[length(divs) + 1]] <- circ(R1, "ring1")
divs[[length(divs) + 1]] <- circ(R2, "ring2")
divs[[length(divs) + 1]] <- circ(R3, "ring3")
divs[[length(divs) + 1]] <- circ(R4, "ring4")
div_df <- do.call(rbind, divs)

hub_df <- data.frame(grp = "hub", x = PX(R_HUB, seq(0, 360, length.out = 401)),
                     y = PY(R_HUB, seq(0, 360, length.out = 401)))

# ---------------------------------------------------------------------
p <- ggplot() +
  geom_polygon(data = poly_df,
               aes(x, y, group = group, fill = fill, colour = line, linewidth = lw)) +
  scale_colour_identity() +
  scale_linewidth_identity() +
  geom_path(data = div_df, aes(x, y, group = grp),
            colour = DIVIDER, linewidth = LW_DIV, lineend = "butt") +
  geom_polygon(data = hub_df, aes(x, y, group = grp), fill = "white",
               colour = DIVIDER, linewidth = LW_DIV) +
  annotate("text", x = 0, y = 0.16, label = "Bile acid", family = FONT,
           size = mm(SZ_PT), colour = "black") +
  annotate("text", x = 0, y = -0.16, label = "receptors", family = FONT,
           size = mm(SZ_PT), colour = "black") +
  scale_fill_identity(na.value = NA) +
  scale_size_identity() +
  coord_fixed(xlim = c(-L, L), ylim = c(-L - 4.6, L), expand = FALSE) +
  theme_void() +
  theme(plot.background = element_rect(fill = "white", colour = NA))

bold_lab <- lab_df[lab_df$bold, , drop = FALSE]
norm_lab <- lab_df[!lab_df$bold, , drop = FALSE]
if (nrow(norm_lab) > 0) {
  p <- p + geom_text(data = norm_lab,
                     aes(x, y, label = lab, angle = angle,
                         hjust = hjust, vjust = vjust, size = size),
                     family = FONT, colour = "black", lineheight = 1.04)
}
if (nrow(bold_lab) > 0) {
  p <- p + geom_text(data = bold_lab,
                     aes(x, y, label = lab, angle = angle,
                         hjust = hjust, vjust = vjust, size = size),
                     family = FONT, fontface = "bold", colour = "black")
}

# ---- icon slots: table + optional automatic icons --------------------
slot_df <- do.call(rbind, slots)
units_per_in <- UNITS_PER_IN
slot_df$icon_file   <- file.path(ICON_DIR, paste0(gsub(":", "_", slot_df$go_id), ".png"))
slot_df$max_icon_in <- round(pmin(slot_df$slot_width, slot_df$slot_depth) * ICON_FILL / units_per_in, 2)
write.csv(slot_df, "icon_slots.csv", row.names = FALSE)
n_icons <- 0
if (dir.exists(ICON_DIR) && requireNamespace("png", quietly = TRUE)) {
  for (j in seq_len(nrow(slot_df))) {
    fn <- slot_df$icon_file[j]
    if (!file.exists(fn)) next
    img <- png::readPNG(fn)
    h <- dim(img)[1]; w <- dim(img)[2]
    side <- min(slot_df$slot_width[j], slot_df$slot_depth[j]) * ICON_FILL
    sw_ <- if (w >= h) side else side * w / h
    sh_ <- if (w >= h) side * h / w else side
    p <- p + annotation_raster(img, xmin = slot_df$x[j] - sw_ / 2, xmax = slot_df$x[j] + sw_ / 2,
                               ymin = slot_df$y[j] - sh_ / 2, ymax = slot_df$y[j] + sh_ / 2,
                               interpolate = TRUE)
    n_icons <- n_icons + 1
  }
} else if (dir.exists(ICON_DIR)) {
  message("icons/ found but the 'png' package is not installed: install.packages('png')")
}

# ---- legend: drawn, not mapped, so it matches the preview exactly ----
if (SHOW_LEGEND) {
  sw <- 0.40; gp <- 0.60
  lx <- -L + 0.3; ly <- -L - 1.0
  dir_rows <- list()
  if (any(funs$direction == "UP"))   dir_rows[[length(dir_rows)+1]] <- c("Receptor UP-regulates this process", UPCOL)
  if (any(funs$direction == "DOWN")) dir_rows[[length(dir_rows)+1]] <- c("Receptor DOWN-regulates this process", DOWNCOL)
  CLASS_ORDER <- names(CLASS_FILL)
  present <- CLASS_ORDER[CLASS_ORDER %in% recs$rec_class]
  cls_rows <- lapply(present, function(cl) c(sentence(cl), unname(CLASS_FILL[cl])))

  blk <- function(x0, y0, title, rows) {
    rects <- do.call(rbind, lapply(seq_along(rows), function(j) {
      y <- y0 - (j - 1) * gp
      data.frame(grp = paste0(title, j), fill = rows[[j]][2],
                 x = c(x0, x0 + sw, x0 + sw, x0),
                 y = c(y, y, y + sw, y + sw), stringsAsFactors = FALSE)
    }))
    txt <- do.call(rbind, lapply(seq_along(rows), function(j) {
      y <- y0 - (j - 1) * gp
      data.frame(x = x0 + sw + 0.20, y = y + sw / 2, lab = rows[[j]][1],
                 stringsAsFactors = FALSE)
    }))
    list(rects = rects, txt = txt, title = data.frame(x = x0, y = y0 + 0.62,
         lab = title, stringsAsFactors = FALSE),
         ybot = y0 - length(rows) * gp)   # one row below the last, as in the preview
  }
  A <- blk(lx, ly, "Outer ring \u2014 direction of regulation (IDA only)", dir_rows)
  B <- blk(lx + 9.6, ly, "Inner ring \u2014 receptor family", cls_rows)
  for (S in list(A, B)) {
    p <- p +
      geom_polygon(data = S$rects, aes(x, y, group = grp, fill = fill),
                   colour = BORDER, linewidth = LW_TILE, inherit.aes = FALSE) +
      geom_text(data = S$txt, aes(x, y, label = lab), hjust = 0, vjust = 0.5,
                family = FONT, size = mm(SZ_PT), colour = "black") +
      geom_text(data = S$title, aes(x, y, label = lab), hjust = 0, vjust = 0.5,
                family = FONT, fontface = "bold", size = mm(SZ_PT), colour = "black")
  }
  cap <- paste(
    "Every text tile is a GO biological-process term with IDA evidence (inferred from direct assay) and cites a PubMed ID.",
    "The outer band's colour is the direction the term states \u2014 either a \"positive/negative regulation of\" prefix, stripped here because",
    "the prefix IS the colour, or a direction verb inside the term name. Terms stating no direction describe participation",
    "rather than regulation and are excluded. Each GO term gets an equal angle, so wedge width reflects the number of terms.",
    "Long terms are shown by an exact GO synonym. GO ids, full names, PubMed IDs are in rec_wheel_functions.csv.", sep = "\n")
  p <- p + annotate("text", x = lx, y = min(A$ybot, B$ybot) + 0.30, label = cap,
                    hjust = 0, vjust = 1, family = FONT, size = mm(SZ_PT - 1.2),
                    colour = "#555555", lineheight = 1.12)
}

# ---- save ------------------------------------------------------------
ok_pdf <- try(ggsave("receptor_wheel.pdf", p, width = FIG_W, height = FIG_H, bg = "white",
                     device = grDevices::cairo_pdf), silent = TRUE)
if (inherits(ok_pdf, "try-error")) {
  ggsave("receptor_wheel.pdf", p, width = FIG_W, height = FIG_H, bg = "white")
}
if (requireNamespace("ragg", quietly = TRUE)) {
  ggsave("receptor_wheel.png", p, width = FIG_W, height = FIG_H, bg = "white", dpi = 400,
         device = ragg::agg_png)
}
if (!requireNamespace("ragg", quietly = TRUE)) {
  ggsave("receptor_wheel.png", p, width = FIG_W, height = FIG_H, bg = "white", dpi = 400)
}
if (requireNamespace("svglite", quietly = TRUE)) {
  ggsave("receptor_wheel.svg", p, width = FIG_W, height = FIG_H, bg = "white",
         device = svglite::svglite)
}

cat(sprintf("wedges=%d  tiles=%d  UP=%d DOWN=%d\n", nrow(recs), nrow(funs),
            sum(funs$direction == "UP"), sum(funs$direction == "DOWN")))
cat(sprintf("R_HUB=%.2f  R1=%.2f  R2=%.2f  R3=%.2f  R4=%.2f  figure %.1f x %.1f in\n",
            R_HUB, R1, R2, R3, R4, FIG_W, FIG_H))
cat(sprintf("icon slots=%d  icons placed=%d  (see icon_slots.csv)\n", nrow(slot_df), n_icons))
o <- order(-ang)
for (j in o) {
  cat(sprintf("   %-9s %5.1f deg  %d tiles @ %gpt\n", recs$receptor[j], ang[[j]],
              length(plan[[recs$receptor[j]]]$tiles), plan[[recs$receptor[j]]]$size))
}
