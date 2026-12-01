process SPECCHECK_CRITERIA {
    tag "$project"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${ workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/python:3.12' :
        'quay.io/biocontainers/python:3.12' }"

    input:
    tuple val(project), path(overrides, stageAs: 'overrides.csv')   // the project's override rows
    path  base, stageAs: 'base.csv'                                  // the criteria they are layered over

    output:
    tuple val(project), path("${project}.speccheck_criteria.csv"), emit: criteria
    tuple val("${task.process}"), val('python'), eval("python3 --version | sed 's/Python //'"), topic: versions, emit: versions_python

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    """
    build_speccheck_criteria.py \\
        --base ${base} \\
        --overrides ${overrides} \\
        ${args} \\
        -o ${project}.speccheck_criteria.csv
    """

    stub:
    """
    cp ${base} ${project}.speccheck_criteria.csv
    """
}
