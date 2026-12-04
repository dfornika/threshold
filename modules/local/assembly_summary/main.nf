process ASSEMBLY_SUMMARY {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/python:3.12' :
        'quay.io/biocontainers/python:3.12' }"

    input:
    tuple val(meta), path(quast), path(checkm2), path(busco)   // checkm2 / busco optional (staged as '' when that tool did not run)

    output:
    tuple val(meta), path("*.assembly_summary.tsv"), emit: summary

    when:
    task.ext.when == null || task.ext.when

    script:
    def prefix = task.ext.prefix ?: "${meta.id}"
    def checkm2_arg = checkm2 ? "--checkm2 ${checkm2}" : ''
    def busco_arg   = busco   ? "--busco ${busco}"     : ''
    """
    parse_assembly_qc.py \\
        --sample ${meta.id} \\
        --platform ${meta.platform} \\
        --assembler ${meta.assembler} \\
        --quast ${quast} \\
        ${checkm2_arg} \\
        ${busco_arg} > ${prefix}.assembly_summary.tsv
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    printf 'sample\\tplatform\\tassembler\\tassembly_n_contigs\\tassembly_total_length_bp\\tassembly_largest_contig_bp\\tassembly_n50_bp\\tassembly_genome_fraction_pct\\tassembly_checkm2_completeness_pct\\tassembly_checkm2_contamination_pct\\tassembly_quast_genomic_features_complete\\tassembly_quast_genomic_features_partial\\tassembly_busco_complete_pct\\tassembly_busco_duplicated_pct\\tassembly_busco_missing_pct\\tassembly_busco_lineage\\n' > ${prefix}.assembly_summary.tsv
    printf '%s\\t%s\\t%s\\tNA\\tNA\\tNA\\tNA\\tNA\\tNA\\tNA\\tNA\\tNA\\tNA\\tNA\\tNA\\tNA\\n' "${meta.id}" "${meta.platform}" "${meta.assembler}" >> ${prefix}.assembly_summary.tsv
    """
}
