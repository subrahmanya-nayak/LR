process FLAIR_ALIGN_CDNAONT {
    tag "$meta.id"
    label 'process_high'

    container "${workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/flair:2.2.0--pyhdfd78af_0' :
        'quay.io/biocontainers/flair:2.2.0--pyhdfd78af_0' }"

    input:
    tuple val(meta), path(genome), val(transcriptome), path(polya_fastq), val(shortread)
    output:
    // Paired tuple for downstream steps (add flair_align_bed to tuple)
    tuple val(meta), path(genome), val(transcriptome), path(polya_fastq), path("${meta.id}.bed"), val(shortread), emit: paired    // Emit BAM and BED files separately if needed
    path "${meta.id}.bam", emit: flair_align_bam
    path "${meta.id}.bed", emit: flair_align_bed
    path "versions.yml", emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    """
    flair align -g $genome -r $polya_fastq --threads $task.cpus -o ${meta.id}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        flair: \$(flair --version 2>&1)
    END_VERSIONS
    """
}
