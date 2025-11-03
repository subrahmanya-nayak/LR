process PacbioAdapterRemoval {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::lima=2.7.1"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/lima:2.7.1--h9ee0642_0' :
        'quay.io/biocontainers/lima:2.7.1--h9ee0642_0' }"

    input:
    tuple val(meta), val(group), val(replicate), val(barcode), path(fastq), val(fasta), val(gtf), val(platform), val(librarytype), val(shortreadbam), path(ccsoutputbam)
    val(waste)

    output:
    tuple val(meta), val(group), val(replicate), val(barcode), path(fastq), val(fasta), val(gtf), val(platform), val(librarytype), val(shortreadbam), path(ccsoutputbam), path("${meta.id}_adapterrm.bam"), emit: pbcadapter_out
    path "versions.yml", emit: versions

    script:
    """
    lima $ccsoutputbam $barcode ${meta.id}_adapterrm.bam --isoseq

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        lima: \$(lima --version)
    END_VERSIONS
    """
}
