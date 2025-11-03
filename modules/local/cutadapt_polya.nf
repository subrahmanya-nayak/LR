process CUTADAPT_POLYA {
    label 'process_medium'
    tag "$meta.id"

    container 'quay.io/biocontainers/pyfastx:2.2.0--py310h397c9d8_1'

    input:
    tuple val(meta), path(fastq)

    output:
    tuple val(meta), path("${meta.id}_trim_polya.fastq"), emit: trimmed
    path "versions.yml"           , emit: versions

    script:
    """
    filterpolyA.py $fastq ${meta.id}_trim_polya.fastq --threads 10

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        python: \$(python --version | sed 's/Python //g')
    END_VERSIONS
    """

/*     conda "bioconda::cutadapt=5.0"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/cutadapt:5.0--py39hbcbf7aa_0' :
        'quay.io/biocontainers/cutadapt:5.0--py39hbcbf7aa_0' }"

    input:
    tuple val(meta), path(fastq)

    output:
    tuple val(meta), path("${meta.id}_trim_polya.fastq"), emit: trimmed
    path "versions.yml"           , emit: versions

    script:
    """
    cutadapt -a "A{10}\$" --error-rate=0.3 -o ${meta.id}_trim_polya.fastq $fastq

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        cutadapt: \$(cutadapt --version)
    END_VERSIONS
    """ */
}
