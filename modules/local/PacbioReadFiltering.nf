process PacbioReadFiltering {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::pbcoretools=1.8.0"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/pbcoretools:1.8.0--py_0' :
        'quay.io/biocontainers/pbcoretools:1.8.0--py_0' }"

    input:
    tuple val(meta), val(group), val(replicate), val(barcode), path(fastq), val(fasta), val(gtf), val(platform), val(librarytype), val(shortreadbam), path(ccsoutputbam), path(adapterrmbam)
    val(waste)

    output:
    tuple val(meta), val(group), val(replicate), val(barcode), path(fastq), val(fasta), val(gtf), val(platform), val(librarytype), val(shortreadbam), path(ccsoutputbam), path(adapterrmbam), path("${meta.id}_filtered.bam"), emit: pbfiltered_out
    path "versions.yml", emit: versions

    script:
    """
    pbfilter --minLength 1000 --minReadScore 0.8 $adapterrmbam > ${meta.id}_filtered.bam

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        pbcoretools: \$(pbfilter --version)
    END_VERSIONS
    """
}
