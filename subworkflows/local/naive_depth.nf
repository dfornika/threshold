//
// Naive depth for every sample: sequenced bases / target size, raw and after
// trimming and dehosting, plus fastp's duplication rate. See bin/naive_depth.py
// for what the target size is and why there is no generic fallback.
//
// The base counts come from the fastp / fastplong reports READ_QC_AND_DEHOSTING
// already makes (the first pass is the bases as sequenced, the final pass the
// bases that flow downstream); nothing is re-read. The reference and the species
// taxid come from other stages, so join them by meta.id, never on the meta map.
//

include { NAIVE_DEPTH                                          } from '../../modules/local/naive_depth/main'
include { parseSpeciesCheck ; speciesCheckValue                } from './species_check_table'

workflow NAIVE_DEPTH_SUMMARY {

    take:
    ch_samples           // tuple(meta, reads) - every sample (the anchor; the reads themselves are not used)
    ch_raw_json          // tuple(meta, json) - fastp / fastplong of the first pass, both platforms
    ch_clean_json        // tuple(meta, json) - fastp / fastplong of the final reads, both platforms
    ch_sample_reference  // tuple(meta, reference fasta[.gz]) - isolates with a reference
    ch_species_check     // tuple(meta, species_check.tsv)
    outdir

    main:

    def ch_ref_by_id   = ch_sample_reference.map { meta, ref -> tuple(meta.id, ref) }
    def ch_taxid_by_id = ch_species_check.map { meta, tsv -> tuple(meta.id, speciesCheckValue(parseSpeciesCheck(tsv.text), 'sylph_top_species_taxid') ?: 'NA') }

    def ch_in = ch_samples
        .map { meta, _reads -> tuple(meta.id, meta) }
        .join(ch_raw_json.map { meta, json -> tuple(meta.id, json) }, remainder: true)
        .join(ch_clean_json.map { meta, json -> tuple(meta.id, json) }, remainder: true)
        .join(ch_ref_by_id, remainder: true)
        .join(ch_taxid_by_id, remainder: true)
        .filter { entry -> entry[1] != null }   // real samples only, not remainder-only rows
        .map { _id, meta, raw, clean, reference, taxid -> tuple(meta, raw ?: [], clean ?: [], reference ?: [], taxid ?: 'NA') }

    def ch_table = channel.value(file("${projectDir}/assets/genome_sizes.tsv", checkIfExists: true))
    def depth_out = NAIVE_DEPTH(ch_in, ch_table)

    // .ifEmpty([]): see subworkflows/local/species_id.nf for why.
    def ch_depth_summary = depth_out.depth
        .map { _meta, file -> file }
        .collectFile(
            name: 'depth_summary.tsv',
            storeDir: "${outdir}/summary/stage_tables",
            sort: { file -> file.name },   // by file name (= sample), so row order is stable across runs
            keepHeader: true,
            skip: 1
        )
        .ifEmpty([])

    emit:
    depth_summary = ch_depth_summary   // path (or []) - one row per sample, for SAMPLE_SUMMARY
}
