process PacbioQualityControl {
    tag "$meta.id"
    label 'process_low'

    conda "bioconda::seqkit=2.5.1"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/seqkit:2.5.1--h9ee0642_0' :
        'quay.io/biocontainers/seqkit:2.5.1--h9ee0642_0' }"

    input:
    tuple val(meta), val(group), val(replicate), val(barcode), path(fastq), val(fasta), val(gtf), val(platform), val(librarytype), val(shortreadbam)
    val(waste)
    output:
    tuple val(meta), val(group), val(replicate), val(barcode), path(fastq), val(fasta), val(gtf), val(platform), val(librarytype), val(shortreadbam), emit: pbqc_out
    path "qc_report.txt", emit: report
    path "versions.yml", emit: versions


    script:
    """
    echo "Waste content: $waste" >> waste_debug.txt
    seqkit stats $fastq > qc_report.txt

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        seqkit: \$(seqkit version)
    END_VERSIONS
    """
}
