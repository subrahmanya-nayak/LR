process FLAIR_CORRECT_CDNAONT {
    tag "$meta.id"
    label 'process_high'

    container "${workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/flair:2.2.0--pyhdfd78af_0' :
        'quay.io/biocontainers/flair:2.2.0--pyhdfd78af_0' }"

    input:
    tuple val(meta), path(genome), path(transcriptome), path(polya_fastq), path(flair_align_bed), val(shortread)
    output:
    // Paired tuple for downstream steps (add flair_corrected_bed to tuple)
    tuple val(meta), path(genome), path(transcriptome), path(polya_fastq), path(flair_align_bed), path("${meta.id}_all_corrected.bed"), val(shortread), emit: paired
    // Emit the corrected BED file alone
    path "${meta.id}_all_corrected.bed", emit: bed
    path "versions.yml", emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def shortread_arg = (shortread && shortread != "null") ? "--shortread $shortread" : ""
    """
    flair correct -q $flair_align_bed -f $transcriptome -g $genome -o ${meta.id} $shortread_arg


    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        flair: \$(flair --version 2>&1)
    END_VERSIONS
    """
}
