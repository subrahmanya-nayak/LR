process FLAIR_QUANTIFY_CDNAONT {
    tag "$meta.id"
    label 'process_high'
    container "${workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/flair:2.2.0--pyhdfd78af_0' :
        'quay.io/biocontainers/flair:2.2.0--pyhdfd78af_0' }"

    input:
    tuple val(meta), val(genome), val(transcriptomegtf), path(polya_fastq), path(flair_align_bed), path(flair_corrected_bed), path(isoforms_bed), path(isoforms_fa), path(isoforms_gtf)


    output:
    path "${meta.id}_flairQuantified.counts.tsv",  emit: flair_quantified_counts
    path "${meta.id}_flairQuantified.tpm.tsv",  emit: flair_quantified_tpm
    path "versions.yml", emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def sanitized_id = meta.id.replaceAll('_', '-')
    """
    echo -e "${sanitized_id}\tcondition1\tsample1\t${polya_fastq}" > flair_quantify_manifestfile
    flair quantify -r flair_quantify_manifestfile -i $isoforms_fa --isoform_bed $isoforms_bed --tpm --trust_ends --stringent --check_splice --threads 40 -o ${meta.id}_flairQuantified
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        flair: \$(flair --version 2>&1)
    END_VERSIONS
    """
}
