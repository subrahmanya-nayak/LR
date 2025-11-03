/*
 * Transcript Discovery and Quantification with FLAIR
 */
include { PacbioQualityControl } from '../../modules/local/PacbioQualityControl'
include { PacbioGenerateCCS } from '../../modules/local/PacbioGenerateCCS'
include { PacbioAdapterRemoval } from '../../modules/local/PacbioAdapterRemoval'
include { PacbioReadFiltering } from '../../modules/local/PacbioReadFiltering'
include { QUANTIFY_TRANSCRIPTS  } from '../../subworkflows/local/quantify_transcripts'
include { QCFASTQ_NANOPLOT_FASTQC } from '../../subworkflows/local/qcfastq_nanoplot_fastqc'
include { CUSTOM_DUMPSOFTWAREVERSIONS } from '../../modules/nf-core/custom/dumpsoftwareversions/main'

workflow PACBIO_CDNA_SUBWORKFLOW {
    take:
    ch_pacbio_cdna
    toolsConfig

    main:
    //ch_pacbio_cdna.view()
    //ch_pacbio_cdna.view { println it.getClass(); println it }
    ch_software_versions = Channel.empty()

    ch_pacbio_cdna_fixed = ch_pacbio_cdna.map { t -> [t[0], t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9]] }

    ch_pacbio_cdna_fixed.view { println "barcode: '${it[3]}' (${it[3] == null ? 'firstnull' : 'firstnot null'})" }
    ch_pacbio_cdna_fixed.view { println "barcode: '${it[3]}' (${it[3] == "" ? 'secondnull' : 'secondnot null'})" }
    ch_pacbio_cdna_fixed.view { println "barcode: '${it[3]}' (${it[3] == " " ? 'thirdnull' : 'thirdnot null'})" }
    ch_with_barcode    = ch_pacbio_cdna_fixed.filter { t -> t[3] != null && t[3].trim() != ""  && t[3] != " "}
    ch_without_barcode = ch_pacbio_cdna_fixed.filter { t -> t[3] == null || t[3].trim() == "" || t[3] == " "}

    // Check if ch_with_barcode is empty
    ch_without_barcode.view {it ->  println "WITHOUT BARCODE: ${it}" }
    ch_with_barcode.view(it -> println "WITH BARCODE: ${it}" )

    ch_with_barcode.count().map { it != 0 }.set { run_qc_flag }
    ch_without_barcode.count().map { it != 0 }.set { dontrun_qc_flag }

    // ch_with_barcode.count()
    //     .map { count ->
    //         def flag = count != 0
    //         println "run_qc_flag: $flag"
    //         return flag
    //     }
    //     .set { run_qc_flag }

//
//    PacbioQualityControl(ch_with_barcode) {
//        when:
//        run_qc_flag
//    }
//    //PacbioQualityControl(ch_with_barcode)
//    PacbioGenerateCCS(PacbioQualityControl.out.pbqc_out){
//        when:
//        run_qc_flag
//    }
//    PacbioGenerateCCS(PacbioQualityControl.out.pbqc_out){
//        when:
//        run_qc_flag
//    }
//    PacbioAdapterRemoval(PacbioGenerateCCS.out.pbccs_out){
//        when:
//        run_qc_flag
//    }
//    filtered_out = PacbioReadFiltering(PacbioAdapterRemoval.out.pbcadapter_out){
//        when:
//        run_qc_flag
//    }
//    // Prepare FLAIR input
//    //ch_flair_input_with_barcode = filtered_out.pbfiltered_out.map { meta, group, replicate, barcode, fastq, fasta, gtf, platform, librarytype, shortread, ccsoutputbam, adapterrmbam, filtered_read -> [meta, fasta, gtf, filtered_read]}{
//    //    when:
//    //    run_qc_flag
//    //}
//
    ch_without_barcode.view()
    ch_flair_input_without_barcode = ch_without_barcode.map { meta, group, replicate, barcode, fastq, fasta, gtf, platform, librarytype, shortread -> [meta, fasta, gtf, fastq, shortread]}
    ch_flair_input = ch_flair_input_without_barcode.mix(ch_flair_input_without_barcode)
    ch_without_barcode.view()

    // QC Integration for PacBio samples
    ch_fastqc_multiqc = Channel.empty()
    if (!params.skip_qc) {
        // Prepare channel for QC (extract meta and fastq file)
        ch_pacbio_qc = ch_without_barcode.map { meta, group, replicate, barcode, fastq, fasta, gtf, platform, librarytype, shortread -> [meta, fastq] }
        /*
         * SUBWORKFLOW: Fastq QC with Nanoplot and fastqc
         */
        QCFASTQ_NANOPLOT_FASTQC ( ch_pacbio_qc, params.skip_nanoplot, params.skip_fastqc)
        ch_software_versions = ch_software_versions.mix(QCFASTQ_NANOPLOT_FASTQC.out.fastqc_version.first().ifEmpty(null))
        ch_fastqc_multiqc    = QCFASTQ_NANOPLOT_FASTQC.out.fastqc_multiqc.ifEmpty([])
    }

    ch_samtools_multiqc = Channel.empty()

    // Prepare input for unified quantification - PacBio has consistent structure
    ch_flair_input
        .map { meta, genome_fasta, ref_gtf, input_data, shortread ->
            [meta, genome_fasta, ref_gtf, input_data, 'pacbio', 'cdna', shortread]
        }
        .set { ch_quantify_input }

    // Use unified quantification subworkflow
    QUANTIFY_TRANSCRIPTS(ch_quantify_input, Channel.empty(), toolsConfig)
    
    // Extract outputs
    ch_transcript_counts            = QUANTIFY_TRANSCRIPTS.out.transcript_counts
    ch_gene_counts                  = QUANTIFY_TRANSCRIPTS.out.gene_counts
    ch_extended_gtf                 = QUANTIFY_TRANSCRIPTS.out.extended_gtf
    ch_sqanti_input                 = QUANTIFY_TRANSCRIPTS.out.sqanti_input
    ch_software_versions            = ch_software_versions.mix(QUANTIFY_TRANSCRIPTS.out.versions.ifEmpty(Channel.empty()))
    
    // For backward compatibility, maintain old variable names
    ch_flair_collapse_isoformsgtf   = ch_extended_gtf
    ch_flair_collapse_forsqanti     = ch_sqanti_input
    ch_flair_versions              = QUANTIFY_TRANSCRIPTS.out.versions.ifEmpty(Channel.empty())

    emit:
    transcript_counts = ch_transcript_counts
    gene_counts = ch_gene_counts
    extended_gtf = ch_extended_gtf
    sqanti_input = ch_sqanti_input
    versions = ch_software_versions
    fastqc_multiqc = ch_fastqc_multiqc
    samtools_multiqc = ch_samtools_multiqc
}

