# Bash Sequence Analysis Pipeline

A menu-driven Bash project for retrieving nucleotide sequences, comparing them with a local reference database and building a tree from aligned sequences. Each task can be run independently through the [terminal](pipeline.sh) or the [Zenity interface](gui.sh).

## Workflow

| Task | Input | Tool | Output |
| --- | --- | --- | --- |
| Retrieve records | NCBI Nucleotide query and record limit | Entrez Direct | FASTA file |
| Search for local matches | Query and reference FASTA files | BLAST+ | Tabular hits in `blast_results.txt` |
| Align sequences | Multi-FASTA file of related sequences | Clustal Omega | `aligned_output.fasta` |
| Estimate a tree | Aligned FASTA file | FastTree | `phylogenetic_tree.nwk` |

For example, to compare the same gene across species, select comparable records covering the same region. Align those sequences and pass the aligned FASTA file to FastTree. The BLAST table can help identify matches, but the corresponding sequences must be selected separately for alignment.

## Project screenshots

The original course presentation and report show how the same tasks were accessed from Bash and Zenity.

<img src="figures/terminal.png" width="600" alt="Bash menu with four analysis tasks, help and exit">

*Figure 1. The terminal menu lets users start at any step.*

| NCBI search | Alignment confirmation |
| --- | --- |
| ![Zenity showing a BRCA2 query in NCBI Nucleotide](figures/query.png) | ![Zenity confirming that the alignment was saved as aligned_output.fasta](figures/alignment.png) |

*Figure 2. The Zenity interface shows an example BRCA2 search and the filename reported after multiple sequence alignment.*

## Run

Use Bash on Linux with the tools for the selected tasks on your PATH. Retrieval requires internet access and Entrez Direct (`esearch` and `efetch`). Local analysis uses BLAST+ (`makeblastdb`, `blastn` or `blastp`), `clustalo` and `FastTree`. The graphical menu also requires Zenity and a desktop session.

```bash
bash pipeline.sh
# Or open the graphical menu
bash gui.sh
```

Use a fresh working directory for each analysis. BLAST database files, search results and trees use fixed names and may be overwritten. The graphical version places BLAST files in `results/`. Protein analysis starts with local protein FASTA files.

## Contributions

Developed as a group project for Introduction to Bioinformatics at Nile University in June 2025. [@Mariam000v](https://github.com/Mariam000v) primarily contributed Bash code for sequence retrieval and alignment and assisted with the Zenity interface, which was led by teammates.
