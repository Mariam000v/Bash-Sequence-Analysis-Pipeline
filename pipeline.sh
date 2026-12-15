#!/usr/bin/env bash
set -o pipefail

# ===============================
# Bioinformatics Automation Script
# ===============================

# --- Help / Usage Information ---
usage() {
    cat << EOF
Usage: $0

This script automates the following bioinformatics tasks:
1. Retrieve sequences from NCBI Nucleotide with Entrez Direct
2. Perform BLAST alignment (nucleotide or protein)
3. Perform Multiple Sequence Alignment (MSA) using Clustal Omega
4. Construct a Phylogenetic Tree using FastTree (nucleotide or protein)

Prerequisites:
- Install required tools if not already installed:
  sudo apt install ncbi-blast+ clustalo fasttree

Steps:
1) Database Retrieval
2) BLAST Alignment
3) Multiple Sequence Alignment (MSA)
4) Phylogenetic Tree Construction

You will be prompted for input files and options.

Example:
bash pipeline.sh

EOF
}

# --- Step 1: Database Retrieval ---
database_retrieval() {
    if ! command -v esearch &> /dev/null || ! command -v efetch &> /dev/null; then
        echo " Error: 'esearch' and 'efetch' are not installed."
        echo " Install Entrez Direct: https://www.ncbi.nlm.nih.gov/books/NBK179288/"
        return 1
    fi

    read -r -p " Enter search term for NCBI database (e.g. 'BRCA1[Gene] AND human[Organism]'): " query
    read -r -p " Enter output FASTA filename (e.g. sequences.fasta): " outfile
    read -r -p " Enter max number of retrieved results. (e.g. 3): " max_result

    if [[ -z "$query" || ! "$max_result" =~ ^[1-9][0-9]*$ || -z "$outfile" || -e "$outfile" ]]; then
        echo "Provide a query, a positive record count and a new output filename."
        return 1
    fi
    esearch -db nucleotide -query "$query" | efetch -start 1 -stop "$max_result" -format fasta > "$outfile"

    if [[ $? -eq 0 ]] && grep -q "^>" "$outfile"; then
        echo " Sequences saved to '$outfile'."
    else
        echo " No sequences retrieved. Check your search term."
        return 1
    fi
}

# --- Step 2: BLAST Alignment ---
blast_alignment() {
    if ! command -v makeblastdb &> /dev/null; then
        echo " Error: 'makeblastdb' not installed."
        echo " Install with: sudo apt install ncbi-blast+"
        return 1
    fi

    echo "Choose BLAST type:"
    echo "1) Nucleotide (blastn)"
    echo "2) Protein (blastp)"
    read -r -p "Enter your choice (1 or 2): " blast_type

    if [[ "$blast_type" == "1" ]]; then
        blast_prog="blastn"
        db_type="nucl"
    elif [[ "$blast_type" == "2" ]]; then
        blast_prog="blastp"
        db_type="prot"
    else
        echo " Invalid choice."
        return 1
    fi

    read -r -p " Enter FASTA file with query sequences for BLAST (e.g. query.fasta): " query_file
    read -r -p " Enter FASTA file with database sequences (e.g. db_sequences.fasta): " db_file

    if [[ ! -f "$query_file" || ! -f "$db_file" ]]; then
        echo " Error: One or both input files not found."
        return 1
    fi

    echo " Creating BLAST database..."
    command -v "$blast_prog" >/dev/null || { echo "Missing $blast_prog"; return 1; }
    makeblastdb -in "$db_file" -dbtype "$db_type" -out blast_db || return 1

    echo " Running BLAST alignment..."
    $blast_prog -query "$query_file" -db blast_db -out blast_results.txt -outfmt 6 || return 1

    echo " BLAST alignment complete. Results saved to 'blast_results.txt'."
}

# --- Step 3: Multiple Sequence Alignment (MSA) ---
multiple_sequence_alignment() {
    if ! command -v clustalo &> /dev/null; then
        echo " Error: 'clustalo' not installed."
        echo " Install with: sudo apt install clustalo"
        return 1
    fi

    read -r -p " Enter FASTA file with sequences for MSA (e.g. sequences.fasta): " msa_input

    if [[ ! -f "$msa_input" ]]; then
        echo " Error: File '$msa_input' not found."
        return 1
    fi

    # Warn if output file exists
    if [[ -f "aligned_output.fasta" ]]; then
        read -r -p " Warning: 'aligned_output.fasta' exists and will be overwritten. Proceed? (y/n): " confirm
        if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
            echo " Operation cancelled by user."
            return 1
        fi
    fi

    echo " Running Multiple Sequence Alignment..."
    clustalo -i "$msa_input" -o aligned_output.fasta --force --outfmt fasta

    if [[ $? -eq 0 && -s aligned_output.fasta ]]; then
        echo " MSA complete. Output saved to 'aligned_output.fasta'."
    else
        echo " MSA may have failed."
        return 1
    fi
}

# --- Step 4: Phylogenetic Tree Construction ---
phylogenetic_tree_construction() {
    if ! command -v FastTree &> /dev/null; then
        echo " Error: 'FastTree' not installed."
        echo " Install with: sudo apt install fasttree"
        return 1
    fi

    read -r -p " Enter aligned FASTA file for tree construction (e.g. aligned_output.fasta): " aligned_file

    if [[ ! -f "$aligned_file" ]]; then
        echo " Error: File '$aligned_file' not found."
        return 1
    fi

    echo "Choose sequence type for FastTree:"
    echo "1) Nucleotide"
    echo "2) Protein"
    read -r -p "Enter your choice (1 or 2): " seq_type

    if [[ "$seq_type" == "1" ]]; then
        fasttree_option="-nt"
    elif [[ "$seq_type" == "2" ]]; then
        fasttree_option=""
    else
        echo " Invalid choice."
        return 1
    fi

    echo " Constructing phylogenetic tree..."
    FastTree $fasttree_option "$aligned_file" > phylogenetic_tree.nwk

    if [[ $? -eq 0 && -s phylogenetic_tree.nwk ]]; then
        echo " Phylogenetic tree saved as 'phylogenetic_tree.nwk'."
        echo " Visualize it online at: https://itol.embl.de/"
    else
        echo " Tree construction may have failed."
        return 1
    fi
}

# --- Main Menu ---
main_menu() {
    while true; do
        echo "=============================="
        echo " Bioinformatics Automation Script"
        echo "=============================="
        echo "1) Retrieve sequences from NCBI"
        echo "2) Run BLAST alignment"
        echo "3) Run Multiple Sequence Alignment (MSA)"
        echo "4) Construct Phylogenetic Tree"
        echo "5) Help"
        echo "6) Exit"
        read -r -p "Enter your choice (1-6): " choice || return 0

        case $choice in
            1) database_retrieval ;;
            2) blast_alignment ;;
            3) multiple_sequence_alignment ;;
            4) phylogenetic_tree_construction ;;
            5) usage ;;
            6) echo "Goodbye!"; exit 0 ;;
            *) echo "Invalid choice. Try again." ;;
        esac

        echo ""
    done
}

# Run the script
if [[ $# -eq 0 ]]; then
    main_menu
else
    usage
fi
