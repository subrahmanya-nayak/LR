include { SQANTI3_QC } from '../../modules/local/sqanti3_qc'

workflow SQANTI3_SUBWORKFLOW_FLAIR {
    take:
    ch_flair_collapse_forsqanti
    //ch_fasta_gtf_bed_refchannel: [ val(meta), path(fasta), path(gtf), path(bed), path(ref_genome) ]
    main:
    // Transform the channel to match SQANTI3_QC input requirements
    ch_flair_collapse_forsqanti
        .map { meta, genome, transcriptomegtf, polya_fastq, flair_align_bed, flair_corrected_bed, isoformsbed, isoformsfa, isoformsgtf ->
            [meta.id, meta.replicate ?: "", meta.barcode ?: "", polya_fastq, genome, transcriptomegtf, polya_fastq, flair_align_bed, flair_corrected_bed, isoformsbed, isoformsfa, isoformsgtf]
        }
        .set { ch_sqanti3_input }
    
    SQANTI3_QC ( ch_sqanti3_input )
    ch_sqanti3_report = SQANTI3_QC.out.sqanti3_report
    sqanti3_version = SQANTI3_QC.out.versions
    emit:
    ch_sqanti3_report
    sqanti3_version
}

