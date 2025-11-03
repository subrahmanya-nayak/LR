process CHOPPER {
    label 'process_medium'
    tag "$meta.id"

    conda "bioconda::chopper=0.9.2"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/chopper:0.9.2--hcdda2d0_0' :
        'quay.io/biocontainers/chopper:0.9.2--hcdda2d0_0' }"

    input:
    tuple val(meta), path(fastq)
    val(toolsConfig)

    output:
    tuple val(meta), path("${meta.id}_chopped.fastq"), emit: chopped
    path "versions.yml"           , emit: versions

    script:
    // Get configuration parameters with fallback defaults
    def quality = toolsConfig ? toolsConfig.getToolParameter('chopper', 'min_quality', 10) : 10
    def length = toolsConfig ? toolsConfig.getToolParameter('chopper', 'min_length', 250) : 250
    def maxLength = toolsConfig ? toolsConfig.getToolParameter('chopper', 'max_length', null) : null
    def headCrop = toolsConfig ? toolsConfig.getToolParameter('chopper', 'head_crop', 0) : 0
    def tailCrop = toolsConfig ? toolsConfig.getToolParameter('chopper', 'tail_crop', 0) : 0
    
    // Build optional arguments
    def maxLengthArg = maxLength ? "--maxlength ${maxLength}" : ""
    def headCropArg = headCrop > 0 ? "--headcrop ${headCrop}" : ""
    def tailCropArg = tailCrop > 0 ? "--tailcrop ${tailCrop}" : ""
    
    """
    chopper -q ${quality} -l ${length} \\
        ${maxLengthArg} \\
        ${headCropArg} \\
        ${tailCropArg} \\
        -i $fastq -t $task.cpus > ${meta.id}_chopped.fastq

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        chopper: \$(chopper --version)
    END_VERSIONS
    """
}
