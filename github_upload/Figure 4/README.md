# Figure 4: repository-scale analysis of bile acid conjugation across human life stages

The queries, metadata filters, input files and code used to make Figure 4.

# Figure 4a legend
Two routes by which bile salt hydrolase (BSH) acts on taurine-conjugated bile acids. In deconjugation,
taurine is removed, leaving the free bile acid. In transamination, taurine is exchanged for another amine
(amino acids, polyamines or biogenic amines), giving a reconjugated bile acid. X = H or OH.

# Figure 4b legend
Repository-scale workflow. Of 7,016 files in the Pan-ReDU download, 2,627 had a life stage. GNPS molecular
networking gave 16,251 library matches, which MassQL queries filtered to 1,234 bile acid features. These
were then summarised by life stage.

# Figure 4c legend
Relative proportions of taurine-conjugated and amino acid/amine/alcohol-conjugated bile acids in human
fecal samples from public repositories, grouped by life stage. Each stacked bar is one sample (n = 666),
with the two classes rescaled to sum to 100%. Samples are sorted by taurine proportion within each life
stage: infancy (n = 344), early childhood (n = 30), adolescence (n = 20), early adulthood (n = 137),
middle adulthood (n = 110) and later adulthood (n = 25).

# Figure 4c discussion
Taurine conjugates made up the larger share in infancy (mean 61%). In every later life stage the amino
acid/amine/alcohol conjugates dominated, with mean taurine shares of 14% in early childhood, 18% in
adolescence, 16% in early adulthood, 33% in middle adulthood and 44% in later adulthood. These are
shares within the two classes only, not of all bile acids. The samples come from different studies and
the groups differ widely in size, so the differences between life stages are descriptive.

# How the figure was made
1. Sample metadata were downloaded from PanReDU (2026-06-18). All rows are *Homo sapiens* (9606), feces.
2. Feature intensities came from GNPS2 feature-based molecular networking
   (task `6358343987224074b9046f945f131ca2`).
3. Bile acids were identified with six MassQL queries (`massql_queries.tsv`). Scans matching
   exactly one query were kept, and conjugation and hydroxylation labels were added **by hand**.
4. Repeated files were removed, including 90 samples deposited in both MassIVE (MSV000084794) and
   Metabolomics Workbench (ST002320). The MassIVE copy was kept.
5. Samples with no bile acid signal, or no taurine or amino acid conjugate signal, were left out.

# Files
| Item | What it is |
|---|---|
| `fig4c_tau_vs_aminoacid_pipeline.R` | Code from the input files to the plot |
| `massql_queries.tsv` | The six MassQL queries |
| `source_files.zip` | Input files, listed below |

| File in `source_files.zip` | What it is |
|---|---|
| `filtered_dataset.csv` | PanReDU metadata, unedited |
| `featuretable_reformatted_precursorintensity.csv` | Precursor intensities from the GNPS2 task, reformatted |
| `postmassql_library_matches.xlsx` | All library matches with the MassQL results |
| `postmassql_library_matches_labelled.csv` | Bile acid matches with the manual labels |

# How to run
1. Install R (panel c was made with R 4.6.2) and the packages `data.table`, `readxl`, `ggplot2`, `scales`.
2. Unzip `source_files.zip` into the same folder as the script.
3. Set that folder in the `setwd` line near the top of the script, then run the whole script.

Panel c is `feature intensity plots/stacked_bar_tau_aminoacid_all_taurine_sorted_Feces.pdf`.
The script also writes the list of plotted samples (`figure4c_sample_list.csv`) and lists of the samples
left out.
