include { GET_TEST_DATA         } from '../../modules/local/get_test_data'
include { GET_NANOLYSE_FASTA    } from '../../modules/local/get_nanolyse_fasta'
include { QCAT                  } from '../../modules/local/qcat'
include { BAM_RENAME            } from '../../modules/local/bam_rename'
include { BAMBU                 } from '../../modules/local/bambu'
include { MULTIQC               } from '../../modules/local/multiqc'

/*
 * SUBWORKFLOW: Consisting of a mix of local and nf-core/modules
 */

include { INPUT_CHECK                      } from '../../subworkflows/local/input_check'
include { PREPARE_GENOME                   } from '../../subworkflows/local/prepare_genome'
include { QCFASTQ_NANOPLOT_FASTQC          } from '../../subworkflows/local/qcfastq_nanoplot_fastqc'
include { ALIGN_GRAPHMAP2                  } from '../../subworkflows/local/align_graphmap2'
include { ALIGN_MINIMAP2                   } from '../../subworkflows/local/align_minimap2'
include { BAM_SORT_INDEX_SAMTOOLS          } from '../../subworkflows/local/bam_sort_index_samtools'
include { SHORT_VARIANT_CALLING            } from '../../subworkflows/local/short_variant_calling'
include { STRUCTURAL_VARIANT_CALLING       } from '../../subworkflows/local/structural_variant_calling'
include { BEDTOOLS_UCSC_BIGWIG             } from '../../subworkflows/local/bedtools_ucsc_bigwig'
include { BEDTOOLS_UCSC_BIGBED             } from '../../subworkflows/local/bedtools_ucsc_bigbed'
include { QUANTIFY_STRINGTIE_FEATURECOUNTS } from '../../subworkflows/local/quantify_stringtie_featurecounts'
/* ##ALAGURAJ INCLUDE## */
include { UNZIP_FASTQ                      } from '../../modules/local/unzip_fastq.nf'
include { CUTADAPT_POLYA                   } from '../../modules/local/cutadapt_polya.nf'
include { CHOPPER                          } from '../../modules/local/chopper.nf'
include { QUANTIFY_FLAIR                   } from '../../subworkflows/local/quantify_flair'
include { CONCAT_FASTQS                    } from '../../modules/local/concat_fastqs.nf'
include { SQANTI3_SUBWORKFLOW              } from '../../subworkflows/local/sqanti3_subworkflow'
include { SQANTI3_SUBWORKFLOW_FLAIR        } from '../../subworkflows/local/sqanti3_subworkflow_flair'

include { SQANTI3BAMBU_SUBWORKFLOW         } from '../../subworkflows/local/sqanti3bambu_subworkflow'
include { DIFFERENTIAL_DESEQ2_DEXSEQ       } from '../../subworkflows/local/differential_deseq2_dexseq'
include { RNA_MODIFICATION_XPORE_M6ANET    } from '../../subworkflows/local/rna_modifications_xpore_m6anet'
include { RNA_FUSIONS_JAFFAL               } from '../../subworkflows/local/rna_fusions_jaffal'

include { QUANTIFY_TRANSCRIPTS             } from '../../subworkflows/local/quantify_transcripts'
include { CUSTOM_DUMPSOFTWAREVERSIONS } from '../../modules/nf-core/custom/dumpsoftwareversions/main'


workflow ONT_CDNA_SUBWORKFLOW {
    take:
    ch_sample
    toolsConfig

    main:
    ch_software_versions = Channel.empty()


    if (!params.skip_demultiplexing) {

        /*
         * MODULE: Demultipexing using qcat
         */
        QCAT ( ch_input_path )
        ch_fastq = Channel.empty()
        QCAT.out.fastq
            .flatten()
            .map { it -> [ it, it.baseName.substring(0,it.baseName.lastIndexOf('.'))] }
            .join(ch_sample, by: 1) // join on barcode
            .map { it -> [ it[2], it[1], it[3], it[4], it[5], it[6] ] }
            .set { ch_fastq }
        ch_software_versions = ch_software_versions.mix(QCAT.out.versions.ifEmpty(null))
    } else {
        // When demultiplexing is skipped, populate ch_fastq from sample sheet for QC and downstream processing
        ch_sample
            .map { it -> [ it[0], it[4], it[3], it[2], it[5], it[6] ] }
            .set { ch_fastq }
    }

    if (params.run_nanolyse) {
        ch_fastq
            .map { it -> [ it[0], it[1] ] }
            .set { ch_fastq_nanolyse }

        if (!params.nanolyse_fasta) {
            if (!isOffline()) {
                GET_NANOLYSE_FASTA()
                GET_NANOLYSE_FASTA.out.ch_nanolyse_fasta
                    .set{ ch_nanolyse_fasta }
            } else {
                exit 1, "NXF_OFFLINE=true or -offline has been set so cannot download lambda.fasta.gz file for running NanoLyse! Please explicitly specify --nanolyse_fasta."
            }
        } else {
            ch_nanolyse_fasta = file(params.nanolyse_fasta, checkIfExists: true)
        }
        /*
         * MODULE: DNA contaminant removal using IsolrontNanoLyse
         */
        NANOLYSE ( ch_fastq_nanolyse, ch_nanolyse_fasta )
        NANOLYSE.out.fastq
            .join( ch_sample )
            .map { it -> [ it[0], it[1], it[3], it[4], it[5], it[6] ]}
            .set { ch_fastq }
        ch_software_versions = ch_software_versions.mix(NANOLYSE.out.versions.first().ifEmpty(null))
    }

    ch_fastqc_multiqc = Channel.empty()
    if (!params.skip_qc) {
        /*
         * SUBWORKFLOW: Fastq QC with Nanoplot and fastqc
         */
        // Debug: View input channel to QC
        ch_fastq.view { it -> println "DEBUG ONT_CDNA ch_fastq input to QC: ${it}" }
        
        QCFASTQ_NANOPLOT_FASTQC ( ch_fastq, params.skip_nanoplot, params.skip_fastqc)
        ch_software_versions = ch_software_versions.mix(QCFASTQ_NANOPLOT_FASTQC.out.fastqc_version.first().ifEmpty(null))
        ch_fastqc_multiqc    = QCFASTQ_NANOPLOT_FASTQC.out.fastqc_multiqc.ifEmpty([])
        
        // Debug: View output from QC subworkflow
        ch_fastqc_multiqc.view { it -> println "DEBUG ONT_CDNA ch_fastqc_multiqc output: ${it}" }
    }

    ch_samtools_multiqc = Channel.empty()

    ch_sample
        .map { it -> [ it[0], it[4] ] }
        .set { ch_fastq_gz_tuples }

    if (!params.skip_unzip){
        UNZIP_FASTQ(ch_fastq_gz_tuples)
        unzippedfastq = UNZIP_FASTQ.out.unzippedfastq
        unzippedfastq.view { it -> println "DEBUG unzip: ${it}" }
        unzippedfastq
            .set { ch_fastq_unzipped_tuples }
    } else {
        ch_fastq_gz_tuples
            .map { it -> [ it[0], it[1] ] }
            .set { ch_fastq_unzipped_tuples }
    }

    if (!params.skip_chopper){
        CHOPPER(ch_fastq_unzipped_tuples, toolsConfig)
        CHOPPER.out.chopped
            .set { ch_fastq_chopped_tuples }
    } else {
        ch_fastq_unzipped_tuples
            .map { it -> [ it[0], it[1] ] }
            .set { ch_fastq_chopped_tuples }
    }

    if (!params.skip_cutadapt_polya){
        // PolyA trim with cutadapt
        CUTADAPT_POLYA(ch_fastq_chopped_tuples)
        CUTADAPT_POLYA.out.trimmed
            .set { ch_fastq_trimmed_tuples }
        ch_fastq_trimmed_tuples.view { it -> println "DEBUG after PolyA: ${it}" }
        /*Getting sampleid, genome, refgtf, polyatrimmedfastq*/
        ch_sample
            .map { it -> [it[0],it[4],it[5],it[6]] }
            .join(ch_fastq_trimmed_tuples, by: 0)
            .set { ch_flair_input }    
        ch_flair_input.view { it -> println "DEBUG cutadapt ch_flair_input: ${it}" }
    } else if (!params.skip_chopper) {
        ch_sample
            .map { it -> [it[0], it[4],it[5],it[6]] }
            .join(ch_fastq_chopped_tuples, by: 0)
            .set { ch_flair_input }    
        ch_flair_input.view { it -> println "DEBUG chopper ch_flair_input: ${it}" }
    } else {
        // EVERYTHING STARTS FROM HERE........
        ch_sample
            .map { it -> [it[0], it[5],it[6],it[4],it[9]]}
            //.join (ch_fastq_unzipped_tuples, by:0)
            .set { ch_flair_input }    
        ch_flair_input.view { it -> println "DEBUG else ch_flair_input: ${it}" }
    } 

    // Prepare input for unified quantification - standardize the channel structure
    ch_flair_input
        .map { tuple ->
            if (tuple.size() == 5) {
                // Case: [meta, fasta, gtf, input_file, shortread] 
                def (meta, fasta, gtf, input_file, shortread) = tuple
                [meta, fasta, gtf, input_file, 'ont', 'cdna', shortread]
            } else {
                // Case: [meta, input_file, fasta, gtf, fastq_file] - from join operations
                def (meta, input_file, fasta, gtf, fastq_file) = tuple
                [meta, fasta, gtf, fastq_file, 'ont', 'cdna', null]
            }
        }
        .set { ch_quantify_input }

    // Use unified quantification subworkflow
    QUANTIFY_TRANSCRIPTS(ch_quantify_input, Channel.empty(), toolsConfig)
    
    // Extract outputs
    ch_transcript_counts            = QUANTIFY_TRANSCRIPTS.out.transcript_counts
    ch_gene_counts                  = QUANTIFY_TRANSCRIPTS.out.gene_counts
    ch_extended_gtf                 = QUANTIFY_TRANSCRIPTS.out.extended_gtf
    ch_sqanti_input                 = QUANTIFY_TRANSCRIPTS.out.sqanti_input
    ch_software_versions            = ch_software_versions.mix(QUANTIFY_TRANSCRIPTS.out.versions.first().ifEmpty(null))
    
    // For backward compatibility, maintain old variable names
    ch_flair_collapse_isoformsgtf   = ch_extended_gtf
    ch_flair_collapse_forsqanti     = ch_sqanti_input
    
    
    emit:
    transcript_counts = ch_transcript_counts
    gene_counts = ch_gene_counts
    extended_gtf = ch_extended_gtf
    sqanti_input = ch_sqanti_input
    versions = ch_software_versions
    fastqc_multiqc = ch_fastqc_multiqc
    samtools_multiqc = ch_samtools_multiqc
}
