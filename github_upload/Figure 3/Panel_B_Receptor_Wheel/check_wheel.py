# Preview mirror of ba_receptor_wheel.R - PREVIEW ONLY.
# Keep the constants below in sync with the TUNABLES block of the R script.
import csv, math, textwrap, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Rectangle
from matplotlib.lines import Line2D
from collections import OrderedDict, Counter

# ---- type: ONE SIZE EVERYWHERE, except the crowded wedges -----------------
# Liberation Sans is metrically identical to Arial, so the preview's fitting
# matches what the R script produces with Arial on Windows.
FONT        = ["Arial", "Liberation Sans", "Helvetica"]
SZ          = 10.0          # everything
SZ_TIGHT    = 8.0           # outer-ring tiles for the crowded receptors
TIGHT       = {"FXR", "PPARa", "PPARg", "MRGPRE"}   # unused since equal tiles
GO_SZ       = 8.0           # ALL GO-term labels (equal tiles, 14 Dec 2026)

# Text metrics, MEASURED in data units per point of font size, not derived
# from figure inches. Deriving them from inches was wrong: with equal aspect
# and a taller ylim (the legend sits below the wheel) the axes does not span
# the figure width, so an inches-based estimate ran ~38% small and labels
# overran their tiles.
# Re-measured 9 Dec 2026 from the actual renderer at this figure size, not
# carried over: the old CHAR_W (0.0115) under-measured by ~4%, which is what
# pushed the long right-hand labels past the outer ring, and the old LINE_H
# (0.0353) over-measured by ~36%, wasting arc on every tile.
CHAR_W   = 0.0122     # width of one average character, units per pt (+2% safety)
CHAR_W_B = 0.0190     # ditto for bold caps (receptor names)
LINE_H   = 0.0262     # line-to-line spacing, units per pt

# ---- geometry -------------------------------------------------------------
R_HUB      = 1.05     # white centre (shrunk; fixed, never derived)
FUN_DEPTH  = 1.975  # halved 14 Dec 2026 (was 3.95); depth given to the icon ring     # radial depth of the function band (holds its own text)
PAD        = 0.16     # gap between a tile edge and its text
TILE_GAP   = 0.26     # degrees trimmed off each function tile
MIN_ANG    = 11.0     # floor on a receptor's wedge, degrees
MAX_ANG    = 40.0     # cap, but never below what the tile text actually needs
ARC_USE    = 0.86     # fraction of a tile's arc the text may occupy
# ---- rings, centre outwards (14 Dec 2026 overhaul) --------------------------
#   hub | receptor ring (unchanged) | ICON ring (empty) | GO-term text ring |
#   thin DIRECTION ring (red/blue) outermost, so colour no longer sits behind text
ICON_DEPTH = 3.075  # 1.10 + the 1.975 taken from the text ring     # radial depth of the empty icon ring
COL_DEPTH  = 0.40     # radial depth of the outer direction ring
ICON_GUIDES = True    # faint outlines marking one icon slot per GO tile
GUIDE      = "#C8C8C8"
TEXTFILL   = "#FFFFFF"
ICON_DIR   = "icons"  # optional: icons/GO_0008284.png etc. are placed automatically
# Text metrics above were measured at a 16 in figure with a 21.9-unit tall
# plot. The wheel is now larger in data units, so the figure grows in step
# (SIDE below) to keep one point = the same data units and the fit valid.
SPAN_REF   = 21.9
SIDE_REF   = 16.0

# ---- colour ---------------------------------------------------------------
# Outer ring (direction): soft red (up) vs soft blue (down). Inner ring (family):
# four cream tones (nuclear = lightest cream, 9 receptors).
# All fills are light tints rather than saturated colours at low alpha - same
# look, but the black text keeps full contrast and PDF/SVG stay flat-filled.
UP, DOWN   = "#BB6E5A", "#5C8097"
NODIR      = "#E2DEDA"
BORDER     = "#000000"      # tile outline
DIVIDER    = "#000000"      # radial line separating receptors
LW_DIV     = 0.8            # thinner than before, and black
LW_TILE    = 0.4
DISC       = "#FFFFFF"
CLSCOL = {"nuclear hormone receptor":             "#F6F0E0",   # lightest cream (9, dominant)
          "GPCR, rhodopsin-like":                 "#EDE3CC",   # second-lightest cream
          "aryl hydrocarbon receptor (bHLH-PAS)": "#D5BF96",   # darkest tan
          "ephrin receptor tyrosine kinase":      "#D5BF96"}   # darkest tan

# ---- labels ---------------------------------------------------------------
# GO writes term names in lower case but gets internal case right already
# (RNA polymerase II, DNA-templated, MAPK, T cell, miRNA). So only the first
# character is capitalised, and only when the first word is not itself a
# case-sensitive token.
KEEP_LOWER = {"miRNA", "mRNA", "mTOR", "tRNA", "rRNA", "siRNA", "cAMP", "cGMP", "pH"}
def sentence(s):
    if not s: return s
    first = s.split()[0]
    if first in KEEP_LOWER or first[:1].isupper():
        return s
    return s[0].upper() + s[1:]

# Receptor display names: Greek letters where that is the correct form.
RECNAME = {"PPARa": "PPARα", "PPARg": "PPARγ", "RORgt": "RORγt"}

P = lambda r, a: (r * math.cos(math.radians(a)), r * math.sin(math.radians(a)))

def band(ax, ri, ro, a0, a1, fc, ec=BORDER, lw=LW_TILE, z=1):
    f = [a0 + (a1 - a0) * j / 28 for j in range(29)]
    pts = [P(ri, x) for x in f] + [P(ro, x) for x in reversed(f)]
    ax.add_patch(Polygon(pts, closed=True, fc=fc, ec=ec, lw=lw, zorder=z))

recs = list(csv.DictReader(open("rec_wheel_receptors.csv", encoding="utf-8")))
funs = list(csv.DictReader(open("rec_wheel_functions.csv", encoding="utf-8")))
byrec = OrderedDict((r["receptor"], []) for r in recs)
for f in funs:
    byrec[f["receptor"]].append(f)

# ---------------------------------------------------------------------------
# Solve the wheel radius. Font size is fixed, so the number of LINES per tile
# is fixed by the band's radial depth; the arc each tile needs is then fixed
# too. The only free variable is the radius at which that arc is measured, so
# R2 is solved for rather than guessed.
# ---------------------------------------------------------------------------
avail_rad = FUN_DEPTH - 2 * PAD

WRAP_SAFETY = 0.95   # wrap a little short: capitals run wider than the average

def wrap_tile(label, size):
    # Greedy wrap that may break AFTER a hyphen ("cyclase-" / "activating"),
    # needed since the text ring was halved: some hyphenated words are longer
    # than the ring is deep. Written out by hand (not textwrap) so that the R
    # script can use exactly the same algorithm; line count sets wedge angles.
    chars = max(6, int(WRAP_SAFETY * avail_rad / (size * CHAR_W)))
    pieces = []                       # (text, ends_a_word)
    for w in label.split():
        parts = w.split("-")
        for i, p_ in enumerate(parts):
            last = i == len(parts) - 1
            pieces.append((p_ if last else p_ + "-", last))
    lines, cur, prev_end = [], "", True
    for txt, end in pieces:
        sep = " " if (cur and prev_end) else ""
        if cur and len(cur) + len(sep) + len(txt) > chars:
            lines.append(cur); cur = txt
        else:
            cur = cur + sep + txt
        prev_end = end
    if cur: lines.append(cur)
    return lines or [label]

plan = {}
arc_total = 0.0
for r in recs:
    k = r["receptor"]
    size = GO_SZ
    tiles = []
    for f in byrec[k]:
        lines = wrap_tile(sentence(f.get("fun_label_short") or f["fun_label"]), size)
        need = len(lines) * size * LINE_H / ARC_USE      # arc, data units
        tiles.append({"f": f, "lines": lines, "size": size, "arc": need})
    # the receptor name is radial now, so it needs one line's worth of arc
    name_arc = SZ * LINE_H * 1.25
    arc = max(sum(t["arc"] for t in tiles), name_arc)
    plan[k] = {"tiles": tiles, "arc": arc, "size": size}
    arc_total += arc

# R2 must be large enough that 360 degrees of circumference covers arc_total,
# after reserving the per-tile angular gaps.
n_tiles = len(funs)
gap_deg = 2 * TILE_GAP * n_tiles + 0.0
usable_frac = max(0.55, (360.0 - gap_deg) / 360.0)
# Solve for the radius where the TEXT ring starts (that is where its arc is
# needed); the receptor ring edge sits ICON_DEPTH inside it, floored at 3.40.
R_text = max(arc_total / (2 * math.pi * usable_frac), 3.40 + 3.075)  # text ring stays where it was
# Receptor ring shrunk (14 Dec 2026): names are regular-weight 10 pt, so the
# ring only needs the longest name plus padding. All freed radius goes to the
# empty icon ring.
REC_DEPTH = 1.55   # measured: MRGPRX4 at regular 10 pt = 1.22 units + 2 x PAD
R1 = R_HUB + REC_DEPTH     # receptor ring outer edge
ICON_DEPTH = R_text - R1   # icon ring takes everything between
R_ALLOC = R_text           # angles allocated where the text actually sits

# Allocate angle. Each wedge has a HARD lower bound - the arc its own text
# needs - so the cap can squeeze a wide wedge but never into overflow.
need = {k: max(MIN_ANG, math.degrees(plan[k]["arc"] / R_ALLOC)) for k in plan}
hard = {k: math.degrees(plan[k]["arc"] / R_ALLOC) for k in plan}
ang = dict(need)
fixed = {}
for _ in range(40):
    free = [k for k in ang if k not in fixed]
    budget = 360.0 - sum(fixed.values())
    tot = sum(need[k] for k in free)
    if tot <= 0: break
    prop = {k: need[k] * budget / tot for k in free}
    newly = False
    for k in free:
        cap = max(MAX_ANG, hard[k])          # never below the text requirement
        if prop[k] > cap:
            fixed[k] = cap; newly = True
        elif prop[k] < max(MIN_ANG, hard[k]):
            fixed[k] = max(MIN_ANG, hard[k]); newly = True
    for k in free:
        if k not in fixed: ang[k] = prop[k]
    for k, v in fixed.items(): ang[k] = v
    if not newly: break
tot = sum(ang.values())
ang = {k: v * 360.0 / tot for k, v in ang.items()}
# EVEN (14 Dec 2026): every GO term gets the same angle, overriding the
# text-driven allocation above; a receptor's wedge = its number of terms.
_nt = {k: max(1, len(plan[k]["tiles"])) for k in plan}
ang = {k: 360.0 * _nt[k] / sum(_nt.values()) for k in plan}

R2 = R1 + ICON_DEPTH       # icon ring  R1..R2
R3 = R2 + FUN_DEPTH        # text ring  R2..R3
R4 = R3 + COL_DEPTH        # colour ring R3..R4
L = R4 + 1.3
SIDE = SIDE_REF * (2 * L + 4.6) / SPAN_REF
fig, ax = plt.subplots(figsize=(SIDE, SIDE))
ax.set_aspect("equal"); ax.axis("off")
plt.rcParams["font.family"] = "sans-serif"
plt.rcParams["font.sans-serif"] = FONT

overflow = []
edges = []
slots = []
a_cur = 90.0
for r in recs:
    k = r["receptor"]
    w = ang[k]
    a1, a0 = a_cur, a_cur - w
    edges.append(a1)
    a_cur = a0
    am = (a0 + a1) / 2
    flip = math.cos(math.radians(am)) < 0

    # ---- band 1: receptor wedge, name set RADIALLY inside the wedge.
    # Radial beats tangential here: a tangential name forces a wide wedge for a
    # long one-word name (MRGPRX4 would need ~34 deg at 10pt), which is exactly
    # the opposite of giving the crowded receptors more room.
    band(ax, R_HUB, R1, a0, a1, CLSCOL.get(r["rec_class"], "#E0DCD8"), lw=0.5)
    disp = RECNAME.get(k, k)
    # anchored toward the OUTER edge of the ring, where a narrow wedge is widest
    rmid = max((R_HUB + R1) / 2, R1 - PAD - len(disp) * SZ * CHAR_W / 2)
    x, y = P(rmid, am)
    ta = am + 180 if flip else am
    ax.text(x, y, disp, rotation=ta, rotation_mode="anchor", ha="center",
            va="center", fontsize=SZ, fontweight="normal", color="black",
            family=FONT, zorder=5)

    # ---- band 2: function tiles, each given angle in proportion to its lines
    tiles = plan[k]["tiles"]
    if not tiles:
        band(ax, R2, R4, a0, a1, "#FAF9F8", lw=LW_TILE)
        continue
    arc_sum = sum(t["arc"] for t in tiles)
    t_cur = a1
    for t in tiles:
        share = w / len(tiles)            # equal angle per term
        u1, u0 = t_cur, t_cur - share
        t_cur = u0
        g = min(TILE_GAP, share * 0.18)
        v0, v1 = u0 + g, u1 - g
        f = t["f"]
        base = {"UP": UP, "DOWN": DOWN}.get(f["direction"], NODIR)
        # icon slot (empty), text tile (white), direction tile (colour)
        # icon + text rings share one boundary between terms (no gap: with a
        # white fill a gap reads as a double line); the colour ring keeps its
        # gaps, which is what separates neighbouring colours.
        if ICON_GUIDES:
            band(ax, R1, R2, u0, u1, "none", ec=GUIDE, lw=0.35)
        band(ax, R2, R3, u0, u1, TEXTFILL, lw=LW_TILE)
        band(ax, R3, R4, v0, v1, base, lw=LW_TILE)
        rm = (R1 + R2) / 2
        slots.append(dict(receptor=k, go_id=f["go_id"], fun_label=f["fun_label"],
                          direction=f["direction"], angle_start=round(u0, 3),
                          angle_end=round(u1, 3), angle_mid=round((v0+v1)/2, 3),
                          r_inner=round(R1, 3), r_outer=round(R2, 3),
                          x=round(P(rm, (v0+v1)/2)[0], 4), y=round(P(rm, (v0+v1)/2)[1], 4),
                          slot_width=round(math.radians(u1 - u0) * (R1 + R2) / 2, 3),
                          slot_depth=round(ICON_DEPTH, 3)))
        tm = (v0 + v1) / 2
        lab = "\n".join(t["lines"])
        need_arc = len(t["lines"]) * t["size"] * LINE_H
        have_arc = math.radians(v1 - v0) * R2
        longest = max(len(c) for c in t["lines"]) * t["size"] * CHAR_W
        if need_arc > have_arc or longest > avail_rad:
            overflow.append((k, f["fun_label"][:40], round(need_arc, 2),
                             round(have_arc, 2), round(longest, 2)))
        # block is anchored flush to the INNER edge; lines inside it are centred.
        # On the left half the block is turned 180 deg so it reads upright, and
        # is anchored by its other end so it still sits against the inner edge.
        x, y = P(R2 + PAD, tm)
        ta, ha = (tm + 180, "right") if flip else (tm, "left")
        ax.text(x, y, lab, rotation=ta, rotation_mode="anchor", ha=ha,
                multialignment="center", va="center", fontsize=t["size"],
                color="black", family=FONT, linespacing=1.04, zorder=5)

# ---- radial dividers: receptor margin carried out through the functions ---
for a in edges:
    x0, y0 = P(R_HUB, a); x1, y1 = P(R4, a)
    ax.add_line(Line2D([x0, x1], [y0, y1], color=DIVIDER, lw=LW_DIV,
                       solid_capstyle="butt", zorder=6))
for rr in (R1, R2, R3, R4):
    th = [i * 360 / 400 for i in range(401)]
    ax.add_line(Line2D([P(rr, t)[0] for t in th], [P(rr, t)[1] for t in th],
                       color=DIVIDER, lw=LW_DIV, zorder=6))

# ---- hub ------------------------------------------------------------------
ax.add_patch(plt.Circle((0, 0), R_HUB, fc=DISC, ec=DIVIDER, lw=LW_DIV, zorder=7))
ax.text(0, 0.16, "Bile acid", ha="center", va="center", fontsize=SZ,
        family=FONT, color="black", zorder=8)
ax.text(0, -0.16, "receptors", ha="center", va="center", fontsize=SZ,
        family=FONT, color="black", zorder=8)

# ---- optional icons: icons/<GO_id with : -> _>.png, placed upright -------
import os
ICON_FILL = 0.80
units_per_in = 1.777   # data units per inch of the axes box (= R UNITS_PER_IN)
placed = 0
for sl in slots:
    fn = os.path.join(ICON_DIR, sl["go_id"].replace(":", "_") + ".png")
    sl["icon_file"] = fn.replace(os.sep, "/")
    sl["max_icon_in"] = round(min(sl["slot_width"], sl["slot_depth"]) * ICON_FILL / units_per_in, 2)
    if os.path.exists(fn):
        img = plt.imread(fn)
        h, w = img.shape[:2]
        side = min(sl["slot_width"], sl["slot_depth"]) * ICON_FILL
        sw_, sh_ = (side, side * h / w) if w >= h else (side * w / h, side)
        ax.imshow(img, extent=(sl["x"]-sw_/2, sl["x"]+sw_/2, sl["y"]-sh_/2, sl["y"]+sh_/2),
                  zorder=9, interpolation="lanczos")
        placed += 1
with open("icon_slots.csv", "w", newline="", encoding="utf-8") as fh:
    wr = csv.DictWriter(fh, fieldnames=list(slots[0].keys()))
    wr.writeheader(); wr.writerows(slots)
print(f"icon slots={len(slots)}  icons placed={placed}  inches per unit={1/units_per_in:.3f}")

# ---- legend ---------------------------------------------------------------
present = {f["direction"] for f in funs}
keys = [("UP", "Receptor UP-regulates this process", UP),
        ("DOWN", "Receptor DOWN-regulates this process", DOWN)]
keys = [x for x in keys if x[0] in present]

CLASS_ORDER = ["nuclear hormone receptor", "GPCR, rhodopsin-like",
               "aryl hydrocarbon receptor (bHLH-PAS)",
               "ephrin receptor tyrosine kinase"]
seen = {r["rec_class"] for r in recs}
classes = [c for c in CLASS_ORDER if c in seen] + sorted(seen - set(CLASS_ORDER))

def legend_block(x0, y0, title, rows, sw=.40, gap=.60):
    ax.text(x0, y0 + .62, title, ha="left", va="center", fontsize=SZ,
            family=FONT, color="black", fontweight="bold")
    y = y0
    for lab, col in rows:
        ax.add_patch(Rectangle((x0, y), sw, sw, facecolor=col,
                               edgecolor=BORDER, lw=LW_TILE))
        ax.text(x0 + sw + .20, y + sw / 2, lab, ha="left", va="center",
                fontsize=SZ, family=FONT, color="black")
        y -= gap
    return y

lx, ly = -L + 0.3, -L - 1.0
y_dir = legend_block(lx, ly, "Outer ring — direction of regulation (IDA only)",
                     [(lab, col) for _k, lab, col in keys])
y_cls = legend_block(lx + 9.6, ly, "Inner ring — receptor family",
                     [(sentence(c), CLSCOL.get(c, "#E0DCD8")) for c in classes])

ax.text(lx, min(y_dir, y_cls) + 0.30,
        "Every text tile is a GO biological-process term with IDA evidence (inferred from direct assay) and cites a PubMed ID.\n"
        "The outer band's colour is the direction the term states — either a \"positive/negative regulation of\" prefix, stripped here because\n"
        "the prefix IS the colour, or a direction verb inside the term name. Terms stating no direction describe participation\n"
        "rather than regulation and are excluded. Each GO term gets an equal angle, so wedge width reflects the number of terms.\n"
        "Long terms are shown by an exact GO synonym. GO ids, full names, PubMed IDs are in rec_wheel_functions.csv.",
        ha="left", va="top", fontsize=SZ - 1.2, family=FONT, color="#555555",
        linespacing=1.45)

ax.set_xlim(-L, L); ax.set_ylim(-L - 4.6, L)
fig.savefig("check_wheel.png", dpi=135, bbox_inches="tight", facecolor="white")

print(f"wedges={len(recs)}  tiles={len(funs)}  {dict(Counter(f['direction'] for f in funs))}")
print(f"R_HUB={R_HUB:.2f}  R1={R1:.2f}  R2={R2:.2f}  R3={R3:.2f}  R4={R4:.2f}  SIDE={SIDE:.1f} in")
print(f"arc needed={arc_total:.2f}  circumference at R2={2*math.pi*R2:.2f}")
print("wedge angles, widest first:")
for k, v in sorted(ang.items(), key=lambda kv: -kv[1]):
    print(f"   {k:<9} {v:5.1f} deg   {len(plan[k]['tiles'])} tiles @ {plan[k]['size']:.0f}pt")
print(f"overflow by estimate: {len(overflow)}")
for o in overflow: print("   ", o)

# ---- verify against the REAL renderer, not the constants ------------------
fig.canvas.draw(); rend = fig.canvas.get_renderer()
inv = ax.transData.inverted()
def measure(txt, size, bold=False):
    t = ax.text(0, -99, txt, fontsize=size, family=FONT,
                fontweight="bold" if bold else "normal", linespacing=1.04)
    bb = t.get_window_extent(renderer=rend); t.remove()
    p0 = inv.transform((bb.x0, bb.y0)); p1 = inv.transform((bb.x1, bb.y1))
    return p1[0]-p0[0], p1[1]-p0[1]
bad = []
for r in recs:
    k = r["receptor"]
    for t in plan[k]["tiles"]:
        widest = max(t["lines"], key=len)
        w, _ = measure(widest, t["size"])
        _, h = measure("\n".join(t["lines"]), t["size"])
        if w > avail_rad + 1e-9:
            bad.append(("RADIAL", k, widest[:34], round(w,3), round(avail_rad,3)))
    nw, _ = measure(RECNAME.get(k, k), SZ, bold=False)
    if nw > (R1 - R_HUB) - 2*PAD:
        bad.append(("NAME", k, RECNAME.get(k,k), round(nw,3), round((R1-R_HUB)-2*PAD,3)))
print(f"MEASURED overflow: {len(bad)}")
for b in bad: print("   ", b)
