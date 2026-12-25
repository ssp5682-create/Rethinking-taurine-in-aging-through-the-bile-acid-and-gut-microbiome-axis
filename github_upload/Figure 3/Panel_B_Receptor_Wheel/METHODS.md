# Methods and provenance — bile acid receptor figure and annotation workbooks

Mohanty Lab. Compiled 9 December 2026. Every figure and table in this folder was
produced by script from a public database. Nothing was written from memory, and
where a number in an earlier version was wrong it is listed in §8 rather than
quietly replaced.

---

## 1. Database releases — cite these

| Source | Release / version | Pulled | Accessed via |
|---|---|---|---|
| GO ontology | release **2026-11-21** | 7 Dec 2026 | QuickGO (`ebi.ac.uk/QuickGO/services`) |
| GOA annotation set | timestamp **2026-07-28 10:08** | 7 Dec 2026 | QuickGO |
| UniProtKB (reviewed / Swiss-Prot) | current at access | 7 Dec 2026 | `rest.uniprot.org` |
| Reactome | release **v98** | 9 Dec 2026 | `reactome.org/ContentService` |
| ChEBI (ligand names only) | current at access | 9 Dec 2026 | EBI OLS4 |
| InterPro (receptor family) | current at access | 7 Dec 2026 | InterPro API, cross-checked against the UniProt `SIMILARITY` comment |
| GO term synonyms (shortened labels) | release not recorded by the download | 14 Dec 2026 | QuickGO (`ebi.ac.uk/QuickGO/services`) |

What feeds the figure: the directional IDA GO terms (GOA, 7 Dec), the receptor
families that colour the inner ring (InterPro + UniProt, 7 Dec), and the exact GO
synonyms used to shorten long labels (QuickGO, 14 Dec). Reactome and ChEBI were
used for the text and workbooks only.

`current.geneontology.org` reported an ontology release date of 2026-08-05 at the
same time QuickGO served 2026-11-21. QuickGO is the source actually used, so its
version is the one quoted. For reproducibility the GOA annotation timestamp
(2026-07-28) matters more than the ontology date.

---

## 2. What was built

**The figure** — `ba_receptor_wheel.R`, a circular receptor wheel. Hub, a ring of
receptor name tiles coloured by receptor family, and an outer ring of function
tiles coloured by direction of regulation. **14 receptors, 35 function tiles.**

**The workbooks** — three, with different scopes, which do not and should not match:

| File | Scope | Rows |
|---|---|---|
| `receptor_functions.xlsx` | Superset reference: all directional annotations, GO *and* UniProt prose, all evidence levels, 15 receptors | 155 |
| `receptor_signalling.xlsx` | First transducing step, obligate partner, pathway membership (2 Dec snapshot; its Reactome sheet is superseded) | 15 |
| `receptor_reactome.xlsx` | Reactome: signed reaction-level regulation, plus pathway membership with full hierarchy | 99 + 74 |

`rec_wheel_functions.csv` and `rec_wheel_receptors.csv` are the authoritative
record of what is actually drawn.

---

## 3. GO pipeline — the figure's only source

### 3.1 Why GOA and not UniProt

The pipeline originally read GO terms from UniProt's `go_p` cross-reference list
on the protein page. That list is a **lossy summary**: it collapses duplicate
annotations to one line per term, drops PubMed IDs and qualifiers, omits some
contributing groups' annotations, and does not flag obsolete terms. It was
replaced with a direct read of the GO Annotation database (GOA) via QuickGO,
paged, retaining per annotation: `evidence_all`, `qualifiers`, `negated`,
`pmids`, `assigned_by`.

Effect of the switch on directional GO terms (15 receptors, broad-term filter
applied): **80 → 92**. Gains: FXR 13→15, AR 5→6, VDR 4→5, MRGPRX4 1→2,
PPARα 16→17, PPARγ 25→31, M3 2→3. One **removal**: EphA2 `GO:0033629`, which
GOA labels `obsolete negative regulation of cell adhesion mediated by integrin`
and which UniProt listed with no obsolescence flag. It is the only obsolete term
in the pull.

Corpus retrieved: **352 biological-process annotations across 15 receptors**,
of which **126 carry IDA** (excluding the obsolete one).

### 3.2 Inclusion rules for a tile on the wheel

A GO annotation is drawn only if **all** of the following hold:

1. Aspect is **biological process**.
2. Evidence includes **IDA** (inferred from direct assay). No IMP, IGI, TAS, ISS,
   IBA or IEA term is drawn, however plausible.
3. The annotation is **not negated** (no `NOT|` qualifier).
4. The term is **not obsolete**.
5. The term **states a direction**, by one of GO's two mechanisms:
   - *prefix form* — `positive regulation of X` / `negative regulation of X`;
   - *verb form* — a direction verb inside the term name, e.g.
     `adenylate cyclase-activating G protein-coupled bile acid receptor
     signaling pathway`.
   The `form` column in the CSV records which. Reading only the prefix form was a
   bug (§8).

Ordering is two-pass. **Tier 1** takes directional terms that survive the
hand-written broad-term exclusion list (`BROAD`). **Tier 2** backfills from
directional terms that `BROAD` excludes, only for receptors that tier 1 left
empty. Of the 35 drawn tiles, **30 are tier 1 and 5 are tier 2**.

Direction split: **16 UP, 19 DOWN.**

### 3.3 What is deliberately not drawn

- **Non-directional IDA terms.** A term outside GO's `regulation of X` branch
  describes **participation**, not regulation, and cannot carry a direction. Of
  the 126 non-obsolete IDA annotations, 70 state a direction and 56 do not, so
  this is common rather than an edge case. Importantly, a missing direction is
  **not** GO's way of saying "both ways": where a process genuinely runs in both
  directions GO annotates **both**, which happens for 7 receptor–process pairs
  here (GR, PPARα, PPARγ ×3, PXR, VDR — all transcription-level terms). These
  cases belong in the text, not as a colour on the figure.
- **Curator prose.** A third pass that substituted UniProt `FUNCTION` sentences
  when a receptor had no directional GO term was retired on 9 Dec 2026. Every
  tile is now a GO term. The prose rows remain in `receptor_functions.xlsx` and
  are still the right source for the text — they are where TGR5's substantive
  biology (GLP-1 secretion, energy expenditure, DIO2) lives.
- **M3 muscarinic (CHRM3).** Removed from the figure: it has no directional GO
  term with IDA evidence; its `adenylate cyclase-inhibiting` term is IBA, a
  computational inference. It remains in `receptor_functions.xlsx`.
- **13 qualifying tiles** are not drawn because `MAX_FUN = 5` caps tiles per
  wedge; 11 of the 13 are PPARγ's. Per-receptor counts are in
  `rec_wheel_receptors.csv` (`n_omitted`).

### 3.4 Receptor classification

Classified at **family level only**, deliberately broad. Four families:
nuclear hormone receptor (9), GPCR rhodopsin-like (3), aryl hydrocarbon receptor
/ bHLH-PAS (1), ephrin receptor tyrosine kinase (1).

Cross-checked between InterPro (computational, uniform coverage) and the UniProt
`SIMILARITY` comment (curator free text, inconsistent depth). They **agree for
three of the four**: IPR001628, IPR001090 and IPR017452 each match the UniProt
comment. **AHR is the exception** — UniProt records no `SIMILARITY` comment for
it, so its bHLH-PAS assignment rests on InterPro IPR039091 alone. The
`class_source` column in `rec_wheel_receptors.csv` states this per receptor, and
`family_check.tsv` holds the full comparison.

### 3.5 Known divergence between the figure and `receptor_functions.xlsx`

This is expected but must not be mistaken for an error:

- **PXR, CAR3, RORγt.** The workbook reports no directional GO term for PXR and
  CAR3, which is correct *under the broad-term filter*. The figure shows them
  because tier 2 bypasses that filter, admitting `GO:0045892` and `GO:0045893`
  (DNA-templated transcription, down and up), `GO:0045944` (transcription by RNA
  Pol II, up) and `GO:0000122`. These five tiles name no target gene and no
  biology — they are precisely what the exclusion list exists to remove. **If
  they are dropped the figure becomes 11 receptors / 30 tiles and agrees with the
  workbook. That decision is open.**
- **MRGPRX4** diverges the other way: `GO:0038184` appears in the workbook but is
  not drawn, because it is IEA-only.

---

## 4. Reactome — used for the text, not the figure

### 4.1 What Reactome does and does not carry

- It **does** encode direction, in the regulation class:
  `PositiveRegulation` / `NegativeRegulation` and the
  `PositiveGeneExpressionRegulation` / `NegativeGeneExpressionRegulation`
  variants. (An earlier statement in the working chat that Reactome has no
  direction was wrong; see §8.)
- It **does not** carry a per-protein evidence code. Every pathway queried
  returned `evidenceType: None`. There is no IDA equivalent, so a Reactome row
  cannot be graded the way a GO annotation can.
- Evidence sits at pathway and reaction level as literature references. 50 of 51
  pathways carry at least one. `isInferred` was `False` throughout, i.e. these
  are manually curated human annotations, not orthology projections.

**Practical rule adopted:** use Reactome to find the claim and the named target,
then cite the primary paper after reading it. Do not cite Reactome as the
evidence for a directional claim.

### 4.2 Pathway membership is participation, not agency

`/data/mapping/UniProt/{acc}/pathways` returns any pathway in which the protein
appears anywhere — as substrate, set member, or regulator of one buried reaction.
Worked example: `R-HSA-1989781 "PPARA activates gene expression"` (173
participants, 41 sub-reactions) is returned for **FXR, PPARγ and AHR** as well as
PPARα. FXR's actual involvement is a single reaction inside it — it negatively
regulates `Expression of CYP7A1`. Writing "FXR participates in PPARA-activated
gene expression" from the pathway name would be wrong.

Two flags guard against this in `receptor_reactome.xlsx`:
a hand-written `CALL` of `generic` (container terms, receptor structural classes,
receptor-as-PTM-substrate) with its reason stated, and the objective
`N participants` (619 for "Class A/1 Rhodopsin-like receptors"; 8 for "Aryl
hydrocarbon receptor signalling").

### 4.3 The reaction-level table

All 51 pathways were descended to terminal reactions (**1,089** of them), giving
**374 regulation links** across **247 distinct regulator entities**. Each
regulator entity was resolved to its UniProt accessions —
`/data/complex/{id}/subunits` then `referenceEntity.identifier` per subunit — and
matched against the 14 receptor accessions. Result: **99 signed regulation rows**
for **7 of the 14 receptors**.

| | rows |
|---|---|
| PPARα | 41 positive |
| PPARγ | 36 positive, 3 negative |
| FXR | 1 positive, 4 negative |
| GR | 3 positive, 2 negative |
| AHR | 4 positive |
| RORγt | 3 positive — **all AMBIGUOUS** |
| AR | 1 positive, 1 negative |

Each row carries a `RECEPTOR-SPECIFIC?` flag derived by walking the regulator
entity tree and recording whether the receptor was reached as an **obligate
component** or as an **interchangeable member of a set**. Sets of the receptor's
own isoforms count as specific; sets containing paralogues do not. **96 of 99 are
receptor-specific. The 3 that are not are all RORγt**, where Reactome's regulator
is the `RORA,B,C` / `RORA,C` DefinedSet — those rows mean "one or more of
RORA/RORB/RORC" and must not be attributed to RORγt alone.

The regulator entity name records the **ligand state**, which is the single most
useful thing here:

- **FXR** acts as `NCOA1,2:RXRA:NR1H4:DCA,CDCA,LCHA` — the **bile-acid-liganded**
  receptor with RXRA and a coactivator (ChEBI 23614 deoxycholate, 36234
  chenodeoxycholate, 29744 lithocholate). It **negatively** regulates
  `Expression of CYP7A1`, `CYP7A1 7-hydroxylates CHOL`, `CYP7B1 7-hydroxylates
  25OH-CHOL` and `27-hydroxycholesterol is 7alpha-hydroxylated`, and
  **positively** regulates `SLC10A2 transports bile salts and acids and Na+`.
  Note that `Expression of CYP7A1` carries a **positive** regulation by
  `PPARA:RXRA` on the same reaction — an opposed pair worth a sentence.
- **AHR** acts as `AHR:TCDD:ARNT` — the **dioxin**-liganded complex (ChEBI
  28119), not a bile acid complex. Flag this if citing it in a bile acid context.
- **PPARα** gives 40 named `Expression of X` targets as a single clean entity,
  `PPARA:RXRA Coactivator complex`. This is the target-gene content GO does not
  record at all.

### 4.4 Why Reactome is not the figure's outer ring

Two automatable selection rules were tested; both fail, leaving ~29 of the 51
pathways to be adjudicated by hand — the same manual burden the `BROAD` list
already carries for GO, with worse coverage.

1. **Hierarchy depth does not separate useful from useless.** `Synthesis of bile
   acids and bile salts via 7alpha-hydroxycholesterol` is L6 and excellent;
   `Nuclear Receptor transcription pathway` is L4 and empty; the circadian clock
   pathways are L2 and fine.
2. **Top-level ancestor gets ~60% then breaks.** Metabolism (12), Circadian clock
   (4), Developmental Biology (5) and Immune System (1) are all usable. But
   Signal Transduction (14) is mostly noise — EphA2 alone contributes 9
   near-identical small-GTPase cycles — while containing the informative
   `Regulation of PTEN gene transcription`; and Gene expression (8) holds the
   useless `Nuclear Receptor transcription pathway` beside the specific
   `FOXO-mediated transcription of oxidative stress, metabolic and neuronal
   genes`.
3. **Coverage would damage the figure.** MRGPRE and MRGPRX4 have **no Reactome
   entry at all**; PXR, CAR3, VDR, TGR5 and EphA2 have **no signed regulation
   row**. A Reactome ring would drop or empty 7 of 14 receptors, and it does not
   rescue PXR or CAR3 — the two whose GO terms are most generic.

---

## 5. Gaps worth stating in the paper

- **MRGPRE, MRGPRX4** — no Reactome entry. Both were characterised as bile acid
  receptors recently and curation has not caught up. Their signalling rests on
  UniProt and GO only. (Independently confirmed by the 2 Dec and 9 Dec pulls.)
- **PXR, CAR3** — no specific, directional, directly-assayed process annotation
  in either database. This is a property of the literature, not of GO: the work
  on them is largely ligand-binding and reporter assays.
- **CAR3 is a splice variant.** UniProt has no separate CAR3 entry, so Q14994
  describes full-length CAR/NR1I3 and every CAR3 row should be read that way.
  The entry carries no splice-variant note — that caveat is ours, not UniProt's.
- **RORγt is constitutively active.** Bile acids acting on it are inverse
  agonists or antagonists; do not describe them as simply switching it off.
- **TGR5** — Reactome gives only a receptor structural class and a generic
  G-αs mechanism. Its substantive biology is in the single GO IDA term
  (`GO:0038184`) and the UniProt prose.
- **FXR's inflammatory annotations conflict.** Down-regulates TNF (IDA), type II
  interferon (IDA), IL-1, IL-2, IL-6 and inflammatory response — but
  **up**-regulates IL-17 production (IDA). "FXR is anti-inflammatory" is too
  simple and any bile acid acting on FXR inherits the ambiguity.
- **PPARγ double-counting.** Reactome curates several of the same targets twice
  (e.g. `Expression of Adiponectin` and `ADIPOQ gene expression is stimulated
  by PPARG:RXRA:MLL4...`). De-duplicate by target gene before quoting a count.
- **Annotation depth reflects research history, not importance.** PPARγ has 31
  directional GO terms, TGR5 has 3. That is decades of PPARγ literature.
- **Assay classification not done.** Splitting each supporting paper into
  cell-free versus cellular assay failed: 21 of 26 papers are abstract-only
  without institutional access, and on the 5 full texts available the automatic
  classifier had a 40% false-positive rate. It appears in no sheet. Penn State
  access to the remaining 21 PDFs would unblock it.
- **Composed bile-acid→function rows are hypotheses.** The
  `BA to function (composed)` sheet chains (bile acid → direction on receptor)
  with (receptor → direction on function). **No paper reports those composed
  effects.** The chain breaks for ordinary reasons: different tissues, cell types
  or species; context the bile acid never reaches; partial agonism, biased
  agonism, competition with endogenous ligands.

---

## 6. Verification performed

- **GO fetch completeness** — `validate_go_fetch.py`, four independent checks.
  Patched to `sys.exit(1)` and print "THIS RUN PROVES NOTHING" when any fetch
  returns no data, because an earlier version reported "0 disagreements" while
  every underlying request had failed.
- **Every drawn tile re-checked against source** — all 35 confirmed to be
  biological-process GO terms with IDA evidence, a stated UP/DOWN direction, no
  `NOT|` negation, each traceable to a record in `go_goa.json` with its GO ID and
  PMIDs. No prose rows, no non-directional tiles, M3 absent.
- **Reactome rows accession-verified** — each of the 99 confirmed by resolving
  the regulator complex to subunits and matching the UniProt accession, not by
  matching a gene symbol in the complex name (which is what an earlier check
  actually did; §8).
- **Text fitting** — label geometry measured in data units rather than estimated
  from figure inches, after the inches-based estimate proved ~38% wrong. 0 of 40
  labels now end outside their tile; 8 did before.
- **R script paste-safety** — verified free of top-level `else` at line start,
  which breaks console paste.

---

## 7. Reproduction

> **In this repository** only `check_wheel.py` and `ba_receptor_wheel.R` from
> the list below are included. The data-collection scripts that built
> `rec_wheel_functions.csv` from GO, UniProt and Reactome are not, and
> re-running them would not reproduce the curated CSV shipped here (the
> shortened GO synonyms were added afterwards). Start from the CSVs.

```
fetch_go_goa.py          # GOA -> go_goa.json          (needs network)
validate_go_fetch.py     # completeness checks; exits 1 if any fetch failed
sync_go_from_goa.py      # rewrites functions_raw.json GO terms from GOA
fetch_functions.py       # UniProt FUNCTION prose + structured evidences
build_wheel_data.py      # -> rec_wheel_{receptors,functions}.csv
check_wheel.py           # Python preview mirror of the R geometry
ba_receptor_wheel.R      # the deliverable figure (ggplot2 only)
build_functions_xlsx.py  # -> receptor_functions.xlsx
build_reactome_xlsx.py   # -> receptor_reactome.xlsx
update_workbook_docs.py  # refreshes the in-workbook documentation sheets
```

Reactome endpoints used: `/data/mapping/UniProt/{acc}/pathways`,
`/data/event/{id}/ancestors`, `/data/query/{id}`,
`/data/participants/{event}/referenceEntities`,
`/data/complex/{id}/subunits`.

Tunables in `build_wheel_data.py`: `MAX_FUN = 5`, `WRAP = 26`,
`EVIDENCE_KEEP = {"IDA"}`.

---

## 8. Errors found and corrected — read before trusting an earlier version

Listed because several produced confidently wrong statements before they were
caught, and because anything quoted from an earlier draft may carry them.

| # | Error | Effect | Status |
|---|---|---|---|
| 1 | `\bactivat\w+` did not match "**trans**activates" (word boundary) | CAR3's entire FUNCTION text lost; a GAPS note then described that zero as a property of the annotation rather than of the regex | Fixed; recovered 7 sentences across 6 receptors |
| 2 | Broad-term filter compared `"DNA"` against a lowercased name | every `regulation of DNA-templated transcription` term leaked into the figure | Fixed; **removed** rows (PXR dropped to zero directional) |
| 3 | Only the prefix form of direction was read | emptied all GPCRs of the single term stating what they transduce | Fixed; verb form now read, recorded in the `form` column |
| 4 | PMIDs scraped from inline prose instead of UniProt's structured `evidences` field | reported "7 of 8 prose rows uncited"; the true number is **one** (CAR3) | Fixed |
| 5 | Audit printed "0 disagreements" while every fetch had failed (rate-limited) | a meaningless result reported as a clean one | Fixed; now fails loudly |
| 6 | Second validation route used `limit` instead of `downloadLimit` → HTTP 400 | scored as "MISMATCH on all 15" | Fixed |
| 7 | `min(evidence_all, key=STRENGTH)` over a tie | 4 false "discrepancies" | Caught before reporting |
| 8 | Figure geometry estimated in inches | ~38% error; 8 labels overflowed their tiles | Fixed with measured data-unit constants |
| 9 | Duplicate code block inserted rather than replaced | 71 tiles instead of 35 | Fixed |
| 10 | A PMC ID guessed for a paper rather than looked up | returned an unrelated article | Fixed; IDs now taken from metadata only |
| 11 | "Reactome carries no direction" | **wrong** — Reactome encodes it in the regulation class. What it lacks is a per-protein evidence code | Corrected 9 Dec 2026 |
| 12 | "FXR accession-verified in these complexes" | the check had silently fallen back to matching the gene symbol in the complex **name** | Redone properly; all 99 rows now accession-verified |
| 13 | "Non-directional GO terms carry more IDA than directional ones (59 vs 54)"; "15 bidirectional cases" | **both wrong**. Recomputed: **70 directional vs 56 non-directional**, the opposite ordering, and **7** bidirectional pairs | Withdrawn 9 Dec 2026. The bidirectionality argument survives; the better-evidenced claim does not |

---

## 9. Draft methods text — adapt, do not paste

> Receptor–process associations were retrieved programmatically from the Gene
> Ontology Annotation database (GOA; annotation set 2026-07-28, GO ontology
> release 2026-11-21) via the QuickGO API, rather than from UniProt protein-page
> cross-references, which summarise annotations without qualifiers, evidence
> detail or obsolescence flags. For each of *n* human receptors, all
> biological-process annotations were retrieved with their evidence codes,
> qualifiers, negation status, supporting PubMed identifiers and assigning group
> (352 annotations total). Figure *N* displays only annotations supported by
> direct assay (evidence code IDA), not negated, not obsolete, and stating a
> direction of regulation — either through GO's `positive/negative regulation of
> X` construction or through a direction verb within the term name — yielding 35
> annotations across 14 receptors. Receptors retaining no qualifying annotation
> were omitted from the figure and are discussed in the text. Receptor families
> were assigned at family level and cross-checked between InterPro and UniProt
> `SIMILARITY` annotations, which agreed for all receptors carrying both (AHR has
> no UniProt `SIMILARITY` comment and was assigned from InterPro alone). Named
> molecular targets and directions of regulation
> reported in the text were obtained separately from Reactome (release v98) by
> descending curated pathways to terminal reactions and retaining cases in which
> a receptor-containing complex was annotated as a positive or negative regulator
> of a named reaction (99 cases across 7 receptors); each regulator complex was
> resolved to its constituent UniProt accessions for confirmation, and cases in
> which the annotated regulator was an interchangeable set of paralogues were
> excluded from receptor-specific claims. Reactome carries no per-protein
> evidence code, so primary literature attached to each reaction was consulted
> before any directional claim was made.

Adjust *n*, figure number, and the receptor count to the final version. If the
five generic transcription tiles are dropped, change 35/14 to 30/11.

## 10. Figure rendering (receptor wheel) — updated 14 Dec 2026 (four-ring layout)

What the wheel shows is unchanged (35 GO biological-process tiles, 14 receptors, all IDA and directional; see §3). These are the drawing rules, so the figure can be reproduced and described.

- **Code and inputs:** `ba_receptor_wheel.R` (ggplot2 ≥ 3.4; `png` optional, for automatic icons) reads `rec_wheel_receptors.csv` and `rec_wheel_functions.csv`. `check_wheel.py` is a Python mirror used to solve and check the layout (0 measured text overflow). The R script was run on 14 Dec 2026 (ggplot2 3.4.4, Liberation Sans = Arial metrics). Its output matched the mirror after four fixes found on that first run: white background (PNG had been transparent), Greek letters and dashes written as Unicode escapes, `strwrap` width +1 to match the mirror's wrapping, and figure size derived from a fixed 1.777 data units per inch so text keeps its size relative to the wheel. Output is 11.4 × 14.0 in.
- **Rings, centre outwards (final, 14 Dec 2026):** hub radius 1.05; (1) receptor ring 1.05–2.60, fill = family, receptor names in **regular-weight** Arial 10 pt set radially and anchored toward the ring's outer edge (ring depth = measured width of the longest name, MRGPRX4, plus padding); (2) empty icon ring 2.60–6.47, one identical slot per GO term with faint grey guide outlines (each fits an icon of about 0.37 in at the 11.4 × 14.0 in output size); (3) GO-term ring 6.47–8.45, white tiles, black text; (4) direction band 8.45–8.85.
- **Direction band:** one segment per GO term. Red = receptor UP-regulates the process, blue = DOWN-regulates, shown as the heatmap's red (#A8452B) and blue (#2E5C7A) at 78% opacity (matches heatmap FILL_ALPHA), written as flat fills (#BB6E5A, #5C8097). Segments are separated by small gaps; the icon and text tiles share a single boundary line.
- **Receptor ring:** three cream tones: nuclear hormone receptors lightest (#F6F0E0), GPCRs middle (#EDE3CC), AHR and EphA2 darkest (#D5BF96; these two share a colour, so wedge labels distinguish them).
- **Icons:** placed by hand, or automatically from `icons/<GO id with : replaced by _>.png`, upright, centred in the slot and scaled to 80% of the slot's smaller side. `icon_slots.csv` gives each slot's GO id, centre, angles and largest icon size in inches.
- **Equal angle per GO term.** Every GO term gets 360/35 degrees, so a receptor's wedge is proportional to its number of terms (1–5) and every icon slot is identical. Space is not allocated by label length. Two labels (the bile-acid-receptor signalling term on TGR5 and MRGPRE) are wider than their slice and spill sideways; these are adjusted by hand.
- **Labels in the published figure were then edited by hand.** Most displayed labels are `fun_label_short` exactly as generated; a few were further reworded in Illustrator for the published figure, so its wording can differ slightly from the CSV. The CSV records the GO-derived label, not the final hand edit.
- **Shortened labels (14 Dec 2026):** where GO lists an **exact** synonym (same meaning, per GO) whose core, after the direction prefix is stripped, is at least 3 characters shorter than the term name, the shortest such synonym is displayed; ties go to the more readable word ("synthesis" over "anabolism"); British-spelling variants were not used; broad, narrow and related synonyms were never used. Synonyms were taken from QuickGO on 14 Dec 2026 (saved as `go_synonyms_quickgo_2026-12-14.json`). 12 of 30 terms changed: cell population proliferation → cell proliferation (GO:0008284, GO:0008285); integrin biosynthetic process → integrin synthesis (GO:0045726); tumor necrosis factor production → TNF production (GO:0032720); very-low-density lipoprotein particle remodeling → VLDL remodeling (GO:0010903); interleukin-17 production → IL-17 production (GO:0032740); phosphatidic acid biosynthetic process → phosphatidic acid synthesis (GO:1905695); leukocyte cell-cell adhesion → leukocyte adhesion (GO:1903038); vitamin D receptor signaling pathway → VDR signaling pathway (GO:0070564); adenylate cyclase-activating G protein-coupled receptor signaling pathway → adenylate cyclase-activating GPCR signaling pathway (GO:0007189); insulin secretion involved in cellular response to glucose stimulus → insulin secretion in response to glucose (GO:0035774); phospholipase C-activating G protein-coupled receptor signaling pathway → PLC-activating GPCR signaling pathway (GO:0007200). GO:0038184 (adenylate cyclase-activating G protein-coupled bile acid receptor signaling pathway) has only broad/related synonyms and keeps its full name. The displayed label is in `fun_label_short` and the synonym used in `short_source`; `fun_label` (the GO name) is unchanged.
- **Type:** Receptor names Arial 10 pt, regular weight (not bold); all GO-term labels Arial 8 pt; legend 10 pt. Terms are sentence-cased (acronyms and gene-style names kept).
- **Label placement:** GO labels sit flush against the inner edge of their tile with their lines centred on each other; on the left half they are turned 180 degrees to read upright. Receptor names are set radially.
- **Dividers:** black, 0.30 mm, one per receptor from hub to outer edge, plus a full circle at each ring boundary.
