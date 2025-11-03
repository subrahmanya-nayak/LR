process FLAIR_COLLAPSE_CDNAONT {
    tag "$meta.id"
    label 'process_high_memory'
    container "${workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/flair:2.2.0--pyhdfd78af_0' :
        'quay.io/biocontainers/flair:2.2.0--pyhdfd78af_0' }"

    input:
    tuple val(meta), path(genome), path(transcriptomegtf), path(polya_fastq), path(flair_align_bed), path(flair_corrected_bed), val(shortread)
    val(toolsConfig)
    
    output:
        tuple val(meta), path(genome), path(transcriptomegtf), path(polya_fastq), path(flair_align_bed), path(flair_corrected_bed), path("${meta.id}.isoforms.bed"), path("${meta.id}.isoforms.fa"), path("${meta.id}.isoforms.gtf"), emit: collapse_paired
        path "${meta.id}.isoforms.fa", emit: flair_collapse_isoformsfa
        path "${meta.id}.isoforms.gtf", emit: flair_collapse_isoformsgtf
        path "${meta.id}.isoforms.bed", emit: flair_collapse_isoformsbed
        path "versions.yml", emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    // Get configuration parameters with fallback defaults
    def stringent = toolsConfig ? toolsConfig.getNestedParameter('flair', 'collapse', 'stringent', false) : false
    def support = toolsConfig ? toolsConfig.getNestedParameter('flair', 'collapse', 'support_threshold', 3) : 3
    
    // Build optional arguments
    def stringentFlag = stringent ? "--stringent" : ""
    
    """
    flair collapse -g $genome -f $transcriptomegtf -r $polya_fastq \\
        -q $flair_corrected_bed \\
        ${stringentFlag} \\
        --support ${support} \\
        --check_splice \\
        --threads $task.cpus \\
        -o ${meta.id}
        
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        flair: \$(flair.py --version 2>&1)
    END_VERSIONS
    """
}
