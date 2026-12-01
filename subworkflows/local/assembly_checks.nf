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

// The assembly table's row (assembly_summary.tsv columns) for a sample whose
// assembler produced nothing: zero contigs and length, everything else NA.
def noAssemblyRow(Map meta) {
    return [meta.id, meta.platform, meta.assembler ?: 'NA', 0, 0, 0, 0, 'NA', 'NA', 'NA', 'NA', 'NA', 'NA', 'NA', 'NA', 'NA'].join('\t') + '\n'
}
