include { SQANTI3_QC } from '../../modules/local/sqanti3_qc'

workflow SQANTI3_SUBWORKFLOW {
    take:
    ch_sample
    ch_bambu_extendedgtf
    //ch_fasta_gtf_bed_refchannel: [ val(meta), path(fasta), path(gtf), path(bed), path(ref_genome) ]
    main:
    ch_sample
        .map  { it -> [ it[3] ] }
        .set  { ch_refgtf }
    ch_sample
        .map  { it -> [ it[2] ] }
        .set  { ch_refgenomefasta }
    ch_sample
        .map  { it -> [ it[0] ] }
        .set  { ch_metaid }

    SQANTI3_QC ( ch_metaid, ch_bambu_extendedgtf, ch_refgtf, ch_refgenomefasta )
    ch_sqanti3_report = SQANTI3_QC.out.sqanti3_report
    sqanti3_version = SQANTI3_QC.out.versions
    emit:
    ch_sqanti3_report
    sqanti3_version
}

