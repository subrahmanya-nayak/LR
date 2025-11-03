process PacbioGenerateCCS {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::pbccs=6.4.0"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/pbccs:6.4.0--h9ee0642_0' :
        'quay.io/biocontainers/pbccs:6.4.0--h9ee0642_0' }"

    input:
    tuple val(meta), val(group), val(replicate), val(barcode), path(fastq), val(fasta), val(gtf), val(platform), val(librarytype), val(shortreadbam)
    val(waste)

    output:
    tuple val(meta), val(group), val(replicate), val(barcode), path(fastq), val(fasta), val(gtf), val(platform), val(librarytype), val(shortreadbam), path("${meta.id}.ccs.bam"),  emit: pbccs_out
    path "versions.yml", emit: versions

    script:
    """
    ccs $fastq ${meta.id}.ccs.bam --min-passes 3 --min-rq 0.99

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        pbccs: \$(ccs --version)
    END_VERSIONS
    """
}
