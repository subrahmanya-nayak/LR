process CONCAT_FASTQS {
    tag "$group-Rep$replicate"
    input:
    val group
    val replicate
    path fastqs
    val barcode
    val fasta
    val gtf
    val other

    output:
    tuple val(group), val(replicate), path("${group}-Rep${replicate}.pooled.fastq.gz"), val(barcode), val(fasta), val(gtf), val(other), emit: pooled

    script:
    """
    cat ${fastqs.join(' ')} > ${group}-Rep${replicate}.pooled.fastq
    gzip ${group}-Rep${replicate}.pooled.fastq
    """
}