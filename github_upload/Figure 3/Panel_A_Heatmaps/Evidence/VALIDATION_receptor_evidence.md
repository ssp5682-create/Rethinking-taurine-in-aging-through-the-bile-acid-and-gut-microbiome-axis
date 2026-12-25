# Receptor-evidence validation - 15 Dec 2026 (final)

## The rule

A pair is kept ONLY where the cited source reports a **ligand assay** (reporter,
transactivation, EC50, IC50, cAMP or Gs recruitment) or **binding** (crystal or cryo-EM
structure, SPR, MST, DSF/thermal shift, radioligand or competitive displacement). Genetic
or functional dependence alone - knockout, knockdown, siRNA, or a phenotype blocked by a
receptor antagonist - does not qualify.

Assay **type** only. Potency, effect size and whether a result is 'strong enough' are never
used to include or exclude: this is a report of the literature. Numbers and caveats sit in
`ba_partners_audit.csv` (`assay_note`).

Evidence is judged against **the whole literature**, not only the reference the sheet
happens to cite for that pair. A sheet reference is often the functional/aging paper, not
the paper that established the molecule as a ligand.

## The figure is now TWO figures

Same data, same colours, same rules; split on the `evidence` column.

| | binding | ligand |
|---|---|---|
| file | `ba_receptor_heatmap_binding.*` | `ba_receptor_heatmap_ligand.*` |
| what it shows | a physical binding experiment | a ligand assay |
| bile acids x receptors | 11 x 15 | 19 x 15 |
| filled cells | 13 | 39 |

Both sheets carry the same 15 receptor columns in the same order (the union of
the two panels); a receptor with no pair in a panel shows as (0). They also share
one cell size (0.4067 x 0.2489 in) and one width (7.50 in), so they stack as a
single split figure. Set `SHARED_COLUMNS <- FALSE` to give each panel only its
own receptors (8 and 10).

Set `SPLIT_BY_EVIDENCE <- FALSE` in the R script for the single combined figure.

## Totals

60 original pairs -> **55 kept** (40 ligand, 15 binding), **5 dropped**.

## Dropped: 5

| Bile acid | Partner | Ref | Why |
|---|---|---|---|
| DCA | PMCA | R31 | R31: 'by targeting PMCA'. Binding not shown. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair. |
| UDCA | FXR | R41; R84 | R41 (acts via FXR, mouse) / R84 (FXR-antagonistic effects, human). No ligand or binding assay. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair. |
| HDCA | TGR5 | R28 | R28: bone protection 'through activation of TGR5' + TGR5 internalisation. No ligand or binding assay. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair. |
| HDCA | FXR | R86 | R86 (Song 2020, read in full): siFXR abolishes the effect. No ligand or binding assay. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair. |
| HDCA | PPARg | R47 | R47 (An 2026, read pp.1-15): myeloid PPARg-KO abolishes the benefit; GW9662 blocks it. Only binding-type datum is in-silico docking to TGR5. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair. |

HDCA is the only bile acid off both figures (3-sucCA has no partner and always was).
Both of the old figure's grey cells were HDCA's, so no unknown-direction cell remains.

### HDCA was searched against the whole literature before dropping
- Zeng 2026, *J Adv Res*, PMID 42858839: states HDCA 'bound TGR5 with higher affinity than
  for FXR', but its Methods are molecular docking, RNA-seq, siRNA knockdown, PKA inhibition
  and an OVX model. The affinity claim is computational.
- PMID 42402612: calls HDCA 'a signaling ligand' for colonic TGR5; validated by expression
  in Caco-2, FMT and in vitro models.
- PMID 42582637: HDCA works through FXR-FGF15 by expression.
- PMC full-text search for HDCA with FXR or PPAR plus luciferase/reporter/EC50 returned only
  reviews restating the functional claims.
No reporter, binding or ligand assay exists for HDCA at TGR5, FXR or PPARg.

## Reinstated: 2

**LCA-TGR5** and **DCA-TGR5** were dropped in an earlier pass because the sheet's cited
references (R33, R14) are functional. That was wrong: TGR5 was *discovered* as a bile acid
receptor, and the founding papers are ligand assays.

- **R92 Kawamata 2003** (*JBC*, PMID 12524422, 10.1074/jbc.M209706200): cAMP production,
  [35S]GTPgS binding in membrane fractions, ERK activation and receptor internalisation in
  CHO cells expressing TGR5.
- Supporting: Maruyama 2002 (*BBRC*, PMID 12419312, 10.1016/s0006-291x(02)02550-0) - rapid,
  dose-dependent cAMP in receptor-expressing but not mock-transfected cells, with a rank
  order of potency across bile acids.

**Not verified:** neither abstract names LCA or DCA, and neither paper is in PMC, so the
per-compound EC50 table is paywalled. Confirm from the PDF before quoting a number. Also
checked: the GPBAR1 cryo-EM structure (Yang 2020 *Nature*, PMID 32698187) is with P395 and
INT-777, not LCA or DCA - so these two belong in the LIGAND panel, not the binding panel.

**R92 is a new reference and is not yet in bile_acid_chain_evidence_v7.xlsx.**

## Look at these on the binding figure

- **Trp-CA / MRGPRE** (R48): the abstract says Trp-CA 'is a ligand of MRGPRE' and that the
  authors 'determine the binding mode'. Whether that mode is experimental or computational
  is not stated. It sits in the binding panel because its tag is `binds`; if the mode turns
  out to be docking, it should move to the ligand panel. Your call - say so and I will move it.
- **DCA-3S / MRGPRX4** (R88): the cryo-EM structure is of DCA-3P, a phosphate mimic, not
  DCA-3S itself. Contrary evidence in R91 (albumin abrogates bile-salt activation).

## Binding evidence that is on NEITHER figure

These are kept in `ba_partners.csv` but filtered out by `RECEPTORS_ONLY` because the partner
is not a receptor. Set `RECEPTORS_ONLY <- FALSE` to show them.

- **LCA / TULP3** (R3, Nature) - binding asserted in title and abstract; assay not named.
- **DCA / STING** (R37) - binding claimed; PREPRINT.
- **LCA / BK channel** (R87) - channel activation, so it would land in the ligand panel.

## Other caveats carried in `assay_note`

- **DCA-M3** (R89): ~18.8% inhibition at 100 uM, p<0.01, no IC50 for DCA itself; the paper's
  IC50s are for the conjugates TDCA (170 uM) and GDCA (250 uM). Kept - a binding assay was run.
- **UDCA-GR** (R85): activates GR into a DNA-binding species but does not elicit transactivation.
- **3-butyryl-CA / FXR** (R20): the abstract reports the 3-O-acyl class; no PMC full text, so
  whether this species was in the assay panel is unchecked.
- **Assay not named in reachable text**: alloLCA-TGR5 and alloLCA-RORgt (R46), GUDCA-FXR (R82/R58).
- **Preprints**: DCA-STING (R37), cholyl-5-ASA-PPARg (R21).
- **R27 (Carino 2019) has an erratum**: *BBA Mol Cell Biol Lipids*, Oct 2026, 10.1016/j.bbalip.2026.159776.

## Workbook (NOT edited)

bile_acid_chain_evidence_v7.xlsx still scores HDCA 3 of 4. Under this rule its receptor flag
fails, so it falls to 2 of 4 and belongs in 'Near-misses & excluded'. Its enzyme flag is
already 0. R92 also needs adding to the References sheet.

## Files
- `ba_partners_audit.csv` - all 60 original pairs with `assay_shown`, `verdict`, `assay_note`
- `ba_partners.csv` - the 55 kept
- `ba_partners_BEFORE_cut.csv` - the 60-pair original
- `ba_receptor_heatmap_binding.*`, `ba_receptor_heatmap_ligand.*`

---

# Per-pair record: why each pair sits where it sits

Every kept pair below gives the paper carrying the receptor-level experiment, one line on
what that experiment is, whether I read the full text or only the abstract, and whether the
source actually names the assay. The same fields are columns in `ba_partners_audit.csv`:
`panel`, `panel_rationale`, `assay_ref`, `assay_experiment`, `assay_source_read`, `assay_named`.

Note `assay_ref` is often NOT the same as `ref`. The sheet's `ref` is frequently the
functional or aging paper for that pair; `assay_ref` is the paper with the receptor-level
experiment. Where they differ, both are kept.

Read from full text: 26 pairs. Abstract only: 29. Assay explicitly named: 45; named only in
part: 2; not named at all: 8.


## Binding figure (15 pairs)

**Rule:** The source reports a physical binding measurement - a structure, a biophysical binding measurement, or displacement of a known ligand - rather than a downstream signalling readout.

**LCA - TULP3** (unknown) **[not on the figure - partner is not a receptor]**  
Experiment [R3]: LCA-TULP3 binding asserted in the title and abstract; TULP3 was identified as the LCA receptor via SIRT1 co-immunoprecipitation proteomics.  
*Read: abstract only. Assay named in source: no - no binding assay named. Sheet ref: R3.*

**LCA - VDR** (activates)  
Experiment [R81]: X-ray crystal structure of the vitamin D receptor ligand-binding domain in complex with LCA.  
*Read: abstract only. Assay named in source: yes - crystal structure. Sheet ref: R24; R81.*

**DCA - STING** (unknown) **[not on the figure - partner is not a receptor]**  
Experiment [R37]: Binding to the transmembrane domain of STING. PREPRINT, not peer reviewed.  
*Read: abstract only. Assay named in source: yes - binding claimed, method not detailed. Sheet ref: R37.*

**isoalloLCA - EphA2** (inhibits)  
Experiment [R39]: Wet validation shows IALCA blocks ephrin-A1 binding to EphA2 at low micromolar (competitive displacement). The ephrin-A1 pocket assignment itself comes from molecular docking and MD.  
*Read: abstract only. Assay named in source: yes - displacement of a known ligand. Sheet ref: R39.*

**3-oxo-LCA - RORgt** (inhibits)  
Experiment [R5]: Microscale thermophoresis (MST) with recombinant human RORgt ligand-binding domain.  
*Read: full text. Assay named in source: yes - MST. Sheet ref: R5.*

**3-oxo-LCA - AR** (inhibits)  
Experiment [R77]: Competitor binding against the androgen receptor ligand-binding domain, with IC50.  
*Read: abstract only. Assay named in source: yes - competitor binding. Sheet ref: R77.*

**3-oxo-LCA - VDR** (activates)  
Experiment [R81]: X-ray crystal structure of the VDR ligand-binding domain in complex with 3-keto LCA.  
*Read: abstract only. Assay named in source: yes - crystal structure. Sheet ref: R81.*

**isoLCA - RORgt** (inhibits)  
Experiment [R6]: Direct binding to the RORgt ligand-binding domain: KD 7.3 uM by differential scanning fluorimetry and 24 uM by surface plasmon resonance.  
*Read: full text. Assay named in source: yes - DSF and SPR. Sheet ref: R6.*

**isoDCA - FXR** (inhibits)  
Experiment [R8]: Thermal shift of the FXR ligand-binding domain, with reduced GW4064-driven reporter activity and limited CDCA coactivator recruitment (antagonist).  
*Read: full text. Assay named in source: yes - thermal shift. Sheet ref: R8.*

**Trp-CA - MRGPRE** (activates)  
Experiment [R48]: Abstract states Trp-CA is a ligand of MRGPRE and that the authors 'determine the binding mode between the two'. The METHOD behind the binding mode is not stated, so whether it is experimental or computational is unknown. PANEL PLACEMENT UNRESOLVED - needs the PDF.  
*Read: abstract only. Assay named in source: no - binding mode asserted, method not stated. Sheet ref: R48.*

**DCA-3S - MRGPRX4** (activates)  
Experiment [R88]: Cryo-EM structure of the MRGPRX4-Gq complex with DCA-3P, a 3-phosphated mimic of DCA-3S. The structure is NOT of DCA-3S itself.  
*Read: abstract only. Assay named in source: yes - cryo-EM, but of a mimic. Sheet ref: R88.*

**3-oxo-D5-LCA - AR** (inhibits)  
Experiment [R77]: Competitor binding against the AR ligand-binding domain; IC50 119.4 nM.  
*Read: abstract only. Assay named in source: yes - competitor binding. Sheet ref: R77.*

**3-oxo-D4-LCA - AR** (inhibits)  
Experiment [R77]: Competitor binding against the AR ligand-binding domain; IC50 133.6 nM.  
*Read: abstract only. Assay named in source: yes - competitor binding. Sheet ref: R77.*

**3-oxo-D46-LCA - AR** (inhibits)  
Experiment [R77]: Competitor binding against the AR ligand-binding domain; IC50 99.7 nM.  
*Read: abstract only. Assay named in source: yes - competitor binding. Sheet ref: R77.*

**DCA - M3 muscarinic** (inhibits)  
Experiment [R89]: Radioligand competition against [3H]-NMS in CHO cells expressing rat M3. DCA itself: ~18.8% inhibition at 100 uM (p<0.01), no IC50 derivable. The paper's IC50s are for the conjugates TDCA (170 uM) and GDCA (250 uM).  
*Read: abstract only. Assay named in source: yes - radioligand competition. Sheet ref: R89.*


## Ligand figure (40 pairs)

**Rule:** The source reports a functional ligand assay at the receptor - reporter, transactivation, EC50/IC50, cAMP or G-protein recruitment - rather than a physical binding measurement.

**LCA - PXR** (activates)  
Experiment [R79]: PXR reported as activated by LCA and its 3-keto metabolite (Staudinger 2001, PNAS).  
*Read: abstract only. Assay named in source: no - activation reported, assay not named. Sheet ref: R79.*

**LCA - FXR** (activates)  
Experiment [R80]: FXR activation with modulation of FXR-coactivator interaction (Parks 1999, Science, 'Bile acids: natural ligands for an orphan nuclear receptor').  
*Read: abstract only. Assay named in source: partly - coactivator interaction named. Sheet ref: R80.*

**LCA - TGR5** (activates)  
Experiment [R92]: cAMP production, [35S]GTPgS binding in membrane fractions, ERK activation and receptor internalisation in CHO cells expressing TGR5 (Kawamata 2003). The per-compound EC50 for LCA sits in the paper's paywalled table and is NOT verified here.  
*Read: abstract only. Assay named in source: yes - cAMP / GTPgS / internalisation, but compound not named in the abstract. Sheet ref: R33; R92.*

**LCA - BK channel** (unknown) **[not on the figure - partner is not a receptor]**  
Experiment [R87]: Activation of BK channels through the accessory beta1 subunit (electrophysiology/pharmacology, not a binding measurement). Off both figures: not a receptor.  
*Read: abstract only. Assay named in source: yes - channel activation. Sheet ref: R87.*

**DCA - FXR** (context-dependent)  
Experiment [R80]: FXR activation (Parks 1999). A second source (R83, Fu 2019) reports antagonism of intestinal FXR, which is why the direction is context-dependent.  
*Read: abstract only. Assay named in source: partly - coactivator interaction named. Sheet ref: R80; R83; R35.*

**DCA - TGR5** (activates)  
Experiment [R92]: cAMP production, [35S]GTPgS binding in membrane fractions, ERK activation and receptor internalisation in CHO cells expressing TGR5 (Kawamata 2003). The per-compound EC50 for DCA sits in the paper's paywalled table and is NOT verified here.  
*Read: abstract only. Assay named in source: yes - cAMP / GTPgS / internalisation, but compound not named in the abstract. Sheet ref: R14; R92.*

**DCA - MRGPRX4** (activates)  
Experiment [R59]: KD determination plus a cell-based reporter assay identifying bile acids as natural MRGPRX4 ligands; DCA among the most active. Contrary evidence in R91: physiological albumin abrogates bile-salt activation.  
*Read: full text. Assay named in source: yes - KD and reporter. Sheet ref: R59.*

**3-oxo-LCA - PXR** (activates)  
Experiment [R79]: PXR reported as activated by LCA and its 3-keto metabolite (Staudinger 2001, PNAS).  
*Read: abstract only. Assay named in source: no - activation reported, assay not named. Sheet ref: R79.*

**UDCA - TGR5** (activates)  
Experiment [R27]: UDCA transactivated GPBAR1 in vitro (Carino 2019). NOTE: this paper carries an erratum, 10.1016/j.bbalip.2026.159776.  
*Read: abstract only. Assay named in source: yes - transactivation. Sheet ref: R27.*

**UDCA - GR** (activates)  
Experiment [R85]: UDCA activates the glucocorticoid receptor into a DNA-binding species; the paper states it does NOT elicit transactivation.  
*Read: abstract only. Assay named in source: yes - GR transformation / DNA binding. Sheet ref: R85.*

**Glu-CA - FXR** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for FXR), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates.  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11.*

**Glu-CA - CAR3** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for CAR3), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates.  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11.*

**Glu-CA - PXR** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for PXR), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates. Glu-CA and Glu-CDCA additionally increased PXR activation in intestinal organoids (R78, Gentry 2024).  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11; R78.*

**Glu-CA - AHR** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for AHR), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates.  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11.*

**Glu-CA - PPARa** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for PPARa), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates.  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11.*

**Glu-CDCA - FXR** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for FXR), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates.  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11.*

**Glu-CDCA - CAR3** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for CAR3), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates.  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11.*

**Glu-CDCA - PXR** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for PXR), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates. Glu-CA and Glu-CDCA additionally increased PXR activation in intestinal organoids (R78, Gentry 2024).  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11; R78.*

**Glu-CDCA - AHR** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for AHR), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates.  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11.*

**Glu-CDCA - PPARa** (activates)  
Experiment [R11]: Luciferase reporter assay (INDIGO Biosciences kit for PPARa), each compound tested individually at a single 50 uM dose; per-compound data in Extended Data Fig. 7a. The paper's sentence groups the glutamate conjugates.  
*Read: full text. Assay named in source: yes - luciferase reporter. Sheet ref: R11.*

**Leu-CA - TGR5** (activates)  
Experiment [R44]: Per-compound EC50 at TGR5 from Gs recruitment and cAMP (Table 1).  
*Read: full text. Assay named in source: yes - Gs recruitment / cAMP, EC50. Sheet ref: R44.*

**Leu-CA - FXR** (activates)  
Experiment [R44]: All 8 microbially conjugated bile salt variants tested in an FXR reporter assay; activation requires a bile-salt importer.  
*Read: full text. Assay named in source: yes - FXR reporter. Sheet ref: R44.*

**Leu-CDCA - TGR5** (activates)  
Experiment [R44]: Per-compound EC50 at TGR5 from Gs recruitment and cAMP (Table 1).  
*Read: full text. Assay named in source: yes - Gs recruitment / cAMP, EC50. Sheet ref: R44.*

**Leu-CDCA - FXR** (activates)  
Experiment [R44]: All 8 microbially conjugated bile salt variants tested in an FXR reporter assay; activation requires a bile-salt importer.  
*Read: full text. Assay named in source: yes - FXR reporter. Sheet ref: R44.*

**Phe-CA - TGR5** (activates)  
Experiment [R44]: Per-compound EC50 at TGR5 from Gs recruitment and cAMP (Table 1).  
*Read: full text. Assay named in source: yes - Gs recruitment / cAMP, EC50. Sheet ref: R44.*

**Phe-CA - FXR** (activates)  
Experiment [R44]: All 8 microbially conjugated bile salt variants tested in an FXR reporter assay; activation requires a bile-salt importer.  
*Read: full text. Assay named in source: yes - FXR reporter. Sheet ref: R44.*

**Phe-CDCA - TGR5** (activates)  
Experiment [R44]: Per-compound EC50 at TGR5 from Gs recruitment and cAMP (Table 1).  
*Read: full text. Assay named in source: yes - Gs recruitment / cAMP, EC50. Sheet ref: R44.*

**Phe-CDCA - FXR** (activates)  
Experiment [R44]: All 8 microbially conjugated bile salt variants tested in an FXR reporter assay; activation requires a bile-salt importer.  
*Read: full text. Assay named in source: yes - FXR reporter. Sheet ref: R44.*

**Tyr-CA - TGR5** (activates)  
Experiment [R44]: Per-compound EC50 at TGR5 from Gs recruitment and cAMP (Table 1). L-Tyr-CA's EC50 was not calculable; D-Tyr-CA was active.  
*Read: full text. Assay named in source: yes - Gs recruitment / cAMP, EC50. Sheet ref: R44.*

**Tyr-CA - FXR** (activates)  
Experiment [R44]: All 8 microbially conjugated bile salt variants tested in an FXR reporter assay; activation requires a bile-salt importer.  
*Read: full text. Assay named in source: yes - FXR reporter. Sheet ref: R44.*

**Tyr-CDCA - TGR5** (activates)  
Experiment [R44]: Per-compound EC50 at TGR5 from Gs recruitment and cAMP (Table 1).  
*Read: full text. Assay named in source: yes - Gs recruitment / cAMP, EC50. Sheet ref: R44.*

**Tyr-CDCA - FXR** (activates)  
Experiment [R44]: All 8 microbially conjugated bile salt variants tested in an FXR reporter assay; activation requires a bile-salt importer.  
*Read: full text. Assay named in source: yes - FXR reporter. Sheet ref: R44.*

**3-butyryl-CA - FXR** (inhibits)  
Experiment [R20]: Intestinal FXR inhibition reported for the 3-O-acylated cholic acid CLASS. No PMC full text is available, so whether 3-butyryl-CA itself was in the assay panel is UNCHECKED.  
*Read: abstract only. Assay named in source: no - class-level, assay not named. Sheet ref: R20.*

**cholyl-5-ASA - PPARg** (activates)  
Experiment [R21]: Markedly enhanced activation of PPAR-gamma in reporter assays. PREPRINT, not peer reviewed.  
*Read: abstract only. Assay named in source: yes - reporter assay. Sheet ref: R21.*

**alloLCA - TGR5** (activates)  
Experiment [R46]: Described as a GPBAR1 agonist 'in vitro'; the reachable abstract does not name the assay.  
*Read: abstract only. Assay named in source: no - assay not named. Sheet ref: R46.*

**alloLCA - RORgt** (inhibits)  
Experiment [R46]: Described as a RORgt inverse agonist 'in vitro'; the reachable abstract does not name the assay.  
*Read: abstract only. Assay named in source: no - assay not named. Sheet ref: R46.*

**CA-MCY - FXR** (inhibits)  
Experiment [R57]: FXR antagonism with IC50 19.9 uM against GW4064-driven activation, measured in a cell-free full-length human FXR / SRCP protein-protein interaction assay. Species-level: this compound was individually assayed. No agonist activity at any concentration.  
*Read: abstract only. Assay named in source: yes - cell-free FXR/SRCP interaction assay, IC50. Sheet ref: R57.*

**CDCA-MCY - FXR** (inhibits)  
Experiment [R57]: FXR antagonism with IC50 1.68 uM against GW4064-driven activation, measured in a cell-free full-length human FXR / SRCP protein-protein interaction assay. Species-level: this compound was individually assayed. No agonist activity at any concentration.  
*Read: abstract only. Assay named in source: yes - cell-free FXR/SRCP interaction assay, IC50. Sheet ref: R57.*

**bMCA-MCY - FXR** (inhibits)  
Experiment [R57]: FXR antagonism with IC50 104.5 uM against GW4064-driven activation, measured in a cell-free full-length human FXR / SRCP protein-protein interaction assay. Species-level: this compound was individually assayed. No agonist activity at any concentration.  
*Read: abstract only. Assay named in source: yes - cell-free FXR/SRCP interaction assay, IC50. Sheet ref: R57.*

**GUDCA - FXR** (inhibits)  
Experiment [R82]: Identified as an intestinal FXR antagonist (Sun 2018; also R58). Neither reachable abstract names the assay.  
*Read: abstract only. Assay named in source: no - assay not named. Sheet ref: R82; R58.*


## Dropped (5 pairs) - on neither figure

**Rule:** the source shows only that the receptor is REQUIRED for the effect (knockout,
knockdown, siRNA, or a phenotype blocked by an antagonist), never that the bile acid acts
on the receptor. Each was re-checked against the wider literature on 15 Dec 2026.

**DCA - PMCA** [R31]  
R31: 'by targeting PMCA'. Binding not shown. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair.

**UDCA - FXR** [R41; R84]  
R41 (acts via FXR, mouse) / R84 (FXR-antagonistic effects, human). No ligand or binding assay. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair.

**HDCA - TGR5** [R28]  
R28: bone protection 'through activation of TGR5' + TGR5 internalisation. No ligand or binding assay. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair.

**HDCA - FXR** [R86]  
R86 (Song 2020, read in full): siFXR abolishes the effect. No ligand or binding assay. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair.

**HDCA - PPARg** [R47]  
R47 (An 2026, read pp.1-15): myeloid PPARg-KO abolishes the benefit; GW9662 blocks it. Only binding-type datum is in-silico docking to TGR5. | Wider-literature search 15 Dec 2026 found no ligand or binding assay for this pair.

