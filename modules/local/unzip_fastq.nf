process UNZIP_FASTQ {
    label 'process_medium'
    tag {meta.id}
    conda "conda-forge::gzip=1.11"

    container "${workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ? 'https://depot.galaxyproject.org/singularity/gzip:1.11' : 'quay.io/biocontainers/gzip:1.11'}"
    
    input:
    tuple val(meta), path(fastq_gz)

    output:
    tuple val(meta), path("${meta.id}.fastq"), emit: unzippedfastq
    path "versions.yml"           , emit: versions

    script:
    """
    echo "DEBUG: meta.id is ${meta.id}"
    echo "DEBUG: fastq_gz is $fastq_gz"
    gunzip -c $fastq_gz > ${meta.id}.fastq
    sleep 10
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
    gzip: \$(gzip --version | head -n 1)
    END_VERSIONS
    """
}

