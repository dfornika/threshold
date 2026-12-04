//
// Checks on an assembler's output.
//
// An assembler can finish without error and still leave nothing: an empty file
// (a negative control, or too few reads) or one with headers but no sequence.
// CheckM2 and others crash on that, so ASSEMBLY_ANALYSIS sets such assemblies
// aside - with a warning and a "no assembly" row in the assembly table - and
// only usable ones go on to QUAST, CheckM2 and BUSCO.
//
// Functions only (no workflow), so they can be tested on their own.
//

// True if the FASTA has no sequence at all: no file content, or only headers
// and blank lines.
def isEmptyFasta(Path fasta) {
    if (fasta.size() == 0) {
        return true
    }
    return !fasta.readLines().any { line -> line.trim() && !line.startsWith('>') }
}

// The assembly table's columns, as bin/parse_assembly_qc.py writes them (a test
// keeps the two in step).
def assemblyColumns() {
    return ['sample', 'platform', 'assembler', 'assembly_n_contigs', 'assembly_total_length_bp', 'assembly_largest_contig_bp', 'assembly_n50_bp', 'assembly_genome_fraction_pct', 'assembly_checkm2_completeness_pct', 'assembly_checkm2_contamination_pct', 'assembly_quast_genomic_features_complete', 'assembly_quast_genomic_features_partial', 'assembly_busco_complete_pct', 'assembly_busco_duplicated_pct', 'assembly_busco_missing_pct', 'assembly_busco_lineage']
}

// The assembly table (header + row, as a per-sample file would be) for a sample
// whose assembler produced nothing: zero contigs and length, everything else NA.
def noAssemblyRow(Map meta) {
    def row = [meta.id, meta.platform, meta.assembler ?: 'NA', 0, 0, 0, 0, 'NA', 'NA', 'NA', 'NA', 'NA', 'NA', 'NA', 'NA', 'NA']
    return assemblyColumns().join('\t') + '\n' + row.join('\t') + '\n'
}
