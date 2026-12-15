#!/usr/bin/env bash
set -o pipefail

command -v zenity >/dev/null || { echo "Zenity is required." >&2; exit 1; }
OUTPUT_DIR="results"

# Function to search database
search_db() {

    # Check for required commands
    if ! command -v esearch &> /dev/null || ! command -v efetch &> /dev/null; then
        echo " Error: 'esearch' and 'efetch' are not installed."
        echo " Install Entrez Direct: https://www.ncbi.nlm.nih.gov/books/NBK179288/"
        return 1
    fi

    query=$(zenity --entry --text="Enter search term for NCBI database (e.g. 'BRCA1[Gene] AND human[Organism]'):")
    if [[ -z "$query" ]]; then
        zenity --warning --title="Cancelled" --text="Operation cancelled by user."
        return 1
    fi

    search_output=$(zenity --entry --text="Enter output FASTA filename (e.g. sequences.fasta):")
    if [[ -z "$search_output" ]]; then
        zenity --warning --title="Cancelled" --text="Operation cancelled by user."
        return 1
    fi

    max_result=$(zenity --entry --text="Enter max number of retrieved results. (e.g. 3):")

    if [[ ! "$max_result" =~ ^[1-9][0-9]*$ || -e "$search_output" ]]; then
        zenity --error --text="Choose a positive record count and a new output filename."
        return 1
    fi

    esearch -db nucleotide -query "$query" | efetch -start 1 -stop "$max_result" -format fasta > "$search_output"
    if [[ $? -ne 0 ]] || ! grep -q "^>" "$search_output"; then
        zenity --error --title="Error" --text="Failed to search database."
        return 1

    else
	zenity --info --title="Success" --text="Search successful.\nResults saved to $search_output"
    fi

}

# Function to perform BLAST alignment with Zenity GUI
blast_alignment() {
    # Check for required commands
    if ! command -v blastn &> /dev/null || ! command -v makeblastdb &> /dev/null || ! command -v blastp &> /dev/null; then
        zenity --error --title="Error" --text="'blastn', 'blastp', or 'makeblastdb' not found.\nPlease install ncbi-blast+."
        return 1
    fi

    # Select BLAST type: nucleotide or protein
    blast_type=$(zenity --list --title="Select BLAST type" --radiolist --column="Select" --column="Type" TRUE "blastn (Nucleotide)" FALSE "blastp (Protein)")
    if [[ -z "$blast_type" ]]; then
        zenity --warning --title="Cancelled" --text="Operation cancelled by user."
        return 1
    fi

    # Select query FASTA file
    query_file=$(zenity --file-selection --title="Select Query FASTA file")
    if [[ ! -f "$query_file" ]]; then
        zenity --error --title="Error" --text="Query file not found."
        return 1
    fi

    # Select database FASTA file
    db_file=$(zenity --file-selection --title="Select Database FASTA file")
    if [[ ! -f "$db_file" ]]; then
        zenity --error --title="Error" --text="Database file not found."
        return 1
    fi

    # Set parameters based on BLAST type
    if [[ "$blast_type" == "blastn (Nucleotide)" ]]; then
        db_type="nucl"
        blast_cmd="blastn"
    else
        db_type="prot"
        blast_cmd="blastp"
    fi

    # Create output directory if it doesn't exist
    mkdir -p "$OUTPUT_DIR" || return 1
    # Create BLAST database
    zenity --info --title="Info" --text="Creating BLAST database..."
    makeblastdb -in "$db_file" -dbtype "$db_type" -out "$OUTPUT_DIR/blast_db"
    if [[ $? -ne 0 ]]; then
        zenity --error --title="Error" --text="Failed to create BLAST database."
        return 1
    fi

    # Run BLAST alignment
    zenity --info --title="Info" --text="Running $blast_cmd alignment..."
    $blast_cmd -query "$query_file" -db "$OUTPUT_DIR/blast_db" -out "$OUTPUT_DIR/blast_results.txt" -outfmt 6
    if [[ $? -ne 0 ]]; then
        zenity --error --title="Error" --text="BLAST alignment failed."
        return 1
    fi

    # Check if results exist and notify user
    if [[ -s "$OUTPUT_DIR/blast_results.txt" ]]; then
        zenity --info --title="Success" --text="BLAST alignment complete.\nResults saved to results/blast_results.txt."
    else
        zenity --info --text="Search completed with no hits."
        return 0
    fi
}

# Function to perform multiple sequence alignment using Clustal Omega
msa_clustalo() {
    # Check for clustalo command
    if ! command -v clustalo &> /dev/null; then
        zenity --error --title="Error" --text="clustalo not found.\nPlease install Clustal Omega."
        return 1
    fi

    # Select input FASTA file for MSA
    msa_input=$(zenity --file-selection --title="Select FASTA file for MSA")
    if [[ ! -f "$msa_input" ]]; then
        zenity --error --title="Error" --text="Input FASTA file not found."
        return 1
    fi

    # Output filename
    msa_output="aligned_output.fasta"

    # Warning before overwriting
    if [[ -f "$msa_output" ]]; then
        confirm=$(zenity --question --title="Overwrite Confirmation" --text="File '$msa_output' exists. Overwrite?" --ok-label="Yes" --cancel-label="No")
        if [[ $? -ne 0 ]]; then
            zenity --info --title="Cancelled" --text="MSA operation cancelled."
            return 1
        fi
    fi

    # Run Clustal Omega
    zenity --info --title="Info" --text="Running Clustal Omega MSA..."
    clustalo -i "$msa_input" -o "$msa_output" --force --outfmt fasta
    if [[ $? -ne 0 ]]; then
        zenity --error --title="Error" --text="Clustal Omega failed."
        return 1
    fi

    zenity --info --title="Success" --text="MSA completed.\nOutput saved to $msa_output."
}

# Function to generate phylogenetic tree using FastTree
phylogenetic_tree() {
    # Check for FastTree command
    if ! command -v FastTree &> /dev/null; then
        zenity --error --title="Error" --text="FastTree not found.\nPlease install FastTree."
        return 1
    fi

    # Select aligned FASTA file (MSA output)
    aligned_file=$(zenity --file-selection --title="Select aligned FASTA file for phylogenetic tree")
    if [[ ! -f "$aligned_file" ]]; then
        zenity --error --title="Error" --text="Aligned FASTA file not found."
        return 1
    fi

    # Ask user if alignment is nucleotide or protein
    seq_type=$(zenity --list --title="Sequence type" --radiolist --column="Select" --column="Type" TRUE "nucleotide" FALSE "protein")
    if [[ -z "$seq_type" ]]; then
        zenity --warning --title="Cancelled" --text="Operation cancelled by user."
        return 1
    fi

    output_tree="phylogenetic_tree.nwk"

    # Run FastTree with appropriate flag
    zenity --info --title="Info" --text="Generating phylogenetic tree with FastTree..."
    if [[ "$seq_type" == "nucleotide" ]]; then
        FastTree -nt "$aligned_file" > "$output_tree"
    else
        FastTree "$aligned_file" > "$output_tree"
    fi

    if [[ $? -ne 0 ]]; then
        zenity --error --title="Error" --text="FastTree failed."
        return 1
    fi

    zenity --info --title="Success" --text="Phylogenetic tree generated.\nSaved to $output_tree."
}

# Main menu using Zenity to select the task
while true; do
    choice=$(zenity --list --title="Bioinformatics Automation" --column="Select Task" --height=300 --width=400 \
        "Search Database" "BLAST Alignment" "Multiple Sequence Alignment (MSA)" "Phylogenetic Tree Construction" "Exit")

    case $choice in

	"Search Database")

	    search_db
	    ;;
        "BLAST Alignment")
            blast_alignment
            ;;
        "Multiple Sequence Alignment (MSA)")
            msa_clustalo
            ;;
        "Phylogenetic Tree Construction")
            phylogenetic_tree
            ;;
        "Exit" | "")
            zenity --info --title="Exit" --text="Exiting the script. Goodbye!"
            exit 0
            ;;
        *)
            zenity --error --title="Error" --text="Invalid selection."
            ;;
    esac
done
