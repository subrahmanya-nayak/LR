////////////////////////////////////////////////////
/* --    IMPORT LOCAL MODULES/SUBWORKFLOWS     -- */
////////////////////////////////////////////////////

import ToolsConfig

include { GET_TEST_DATA         } from '../modules/local/get_test_data'
include { GET_NANOLYSE_FASTA    } from '../modules/local/get_nanolyse_fasta'
include { QCAT                  } from '../modules/local/qcat'
include { BAM_RENAME            } from '../modules/local/bam_rename'
include { BAMBU                 } from '../modules/local/bambu'
include { MULTIQC               } from '../modules/local/multiqc'

/*
 * SUBWORKFLOW: Consisting of a mix of local and nf-core/modules
 */

include { INPUT_CHECK                      } from '../subworkflows/local/input_check'
include { PREPARE_GENOME                   } from '../subworkflows/local/prepare_genome'
include { QCFASTQ_NANOPLOT_FASTQC          } from '../subworkflows/local/qcfastq_nanoplot_fastqc'
include { ALIGN_GRAPHMAP2                  } from '../subworkflows/local/align_graphmap2'
include { ALIGN_MINIMAP2                   } from '../subworkflows/local/align_minimap2'
include { BAM_SORT_INDEX_SAMTOOLS          } from '../subworkflows/local/bam_sort_index_samtools'
include { SHORT_VARIANT_CALLING            } from '../subworkflows/local/short_variant_calling'
include { STRUCTURAL_VARIANT_CALLING       } from '../subworkflows/local/structural_variant_calling'
include { BEDTOOLS_UCSC_BIGWIG             } from '../subworkflows/local/bedtools_ucsc_bigwig'
include { BEDTOOLS_UCSC_BIGBED             } from '../subworkflows/local/bedtools_ucsc_bigbed'
include { QUANTIFY_STRINGTIE_FEATURECOUNTS } from '../subworkflows/local/quantify_stringtie_featurecounts'
/* ##ALAGURAJ INCLUDE## */
include { UNZIP_FASTQ                      } from '../modules/local/unzip_fastq.nf'
include { CUTADAPT_POLYA                   } from '../modules/local/cutadapt_polya.nf'
include { CHOPPER                          } from '../modules/local/chopper.nf'
include { QUANTIFY_FLAIR                   } from '../subworkflows/local/quantify_flair'
include { CONCAT_FASTQS                    } from '../modules/local/concat_fastqs.nf'
include { SQANTI3_SUBWORKFLOW              } from '../subworkflows/local/sqanti3_subworkflow'
include { SQANTI3_SUBWORKFLOW_FLAIR        } from '../subworkflows/local/sqanti3_subworkflow_flair'

include { SQANTI3BAMBU_SUBWORKFLOW         } from '../subworkflows/local/sqanti3bambu_subworkflow'
include { SQANTI3_UNIFIED                  } from '../subworkflows/local/sqanti3_unified'
include { DIFFERENTIAL_DESEQ2_DEXSEQ       } from '../subworkflows/local/differential_deseq2_dexseq'
include { RNA_MODIFICATION_XPORE_M6ANET    } from '../subworkflows/local/rna_modifications_xpore_m6anet'
include { RNA_FUSIONS_JAFFAL               } from '../subworkflows/local/rna_fusions_jaffal'

include { ONT_DIRECTRNA_SUBWORKFLOW } from '../subworkflows/local/ont_directrna_subworkflow.nf'
include { ONT_CDNA_SUBWORKFLOW } from '../subworkflows/local/ont_cdna_subworkflow.nf'

include { PACBIO_CDNA_SUBWORKFLOW } from '../subworkflows/local/pacbio_cdna_subworkflow.nf'


////////////////////////////////////////////////////
/* --    IMPORT NF-CORE MODULES/SUBWORKFLOWS   -- */
////////////////////////////////////////////////////

/*
 * MODULE: Installed directly from nf-core/modules
 */
include { NANOLYSE                    } from '../modules/nf-core/nanolyse/main'
include { CUSTOM_DUMPSOFTWAREVERSIONS } from '../modules/nf-core/custom/dumpsoftwareversions/main'

/*
 * SUBWORKFLOW: Consisting entirely of nf-core/modules
 */

// Function to check if running offline
def isOffline() {
    try {
        return NXF_OFFLINE as Boolean
    }
    catch( Exception e ) {
        return false
    }
}

////////////////////////////////////////////////////
/* --           RUN MAIN WORKFLOW              -- */
////////////////////////////////////////////////////



workflow ISOLRONT{
    ////////////////////////////////////////////////////
    /* --          CONFIG FILES                    -- */
    ////////////////////////////////////////////////////
    // Info required for completion email and summary
    def multiqc_report      = []
    ch_multiqc_config        = file("$baseDir/assets/multiqc_config.yml", checkIfExists: true)
    ch_multiqc_custom_config = params.multiqc_config ? Channel.fromPath(params.multiqc_config) : Channel.empty()

    ////////////////////////////////////////////////////
    /* --     INITIALIZE YAML CONFIGURATION        -- */
    ////////////////////////////////////////////////////
    // Initialize tools configuration from YAML
    def toolsConfig = new ToolsConfig()
    toolsConfig.setProjectDir(workflow.projectDir.toString())
    
    // Load user configuration if provided
    if (params.tools_config) {
        log.info "Loading tool configuration from: ${params.tools_config}"
        toolsConfig.loadUserConfig(params.tools_config)
    } else {
        log.info "Using default tool configuration"
    }

    
    /*
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
        VALIDATE INPUTS
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    */

    def summary_params = NfcoreSchema.paramsSummaryMap(workflow, params)

    ////////////////////////////////////////////////////
    /* --          VALIDATE INPUTS                 -- */
    ////////////////////////////////////////////////////

    // Check input path parameters to see if they exist
    checkPathParamList = [ params.input, params.multiqc_config ]
    for (param in checkPathParamList) { if (param) { file(param, checkIfExists: true) } }

    // Check mandatory parameters (missing protocol or profile will exit the run.)
    if (params.input) {
        ch_input = file(params.input)
    } else {
        exit 1, 'Input samplesheet not specified!'
    }


    if (!params.skip_demultiplexing) {
        if (!params.barcode_kit) {
            params.barcode_kit = 'Auto'
        }

        def qcatBarcodeKitList = ['Auto', 'RBK001', 'RBK004', 'NBD103/NBD104',
                                'NBD114', 'NBD104/NBD114', 'PBC001', 'PBC096',
                                'RPB004/RLB001', 'PBK004/LWB001', 'RAB204', 'VMK001', 'DUAL']

        if (params.barcode_kit && qcatBarcodeKitList.contains(params.barcode_kit)) {
            if (params.input_path) {
                ch_input_path = Channel.fromPath(params.input_path, checkIfExists: true)
            } else {
                exit 1, "Please specify a valid input fastq file to perform demultiplexing!"
            }
        } else {
            exit 1, "Please provide a barcode kit to demultiplex with qcat. Valid options: ${qcatBarcodeKitList}"
        }
    }


    if (!params.skip_alignment) {
        if (params.aligner != 'minimap2' && params.aligner != 'graphmap2') {
            exit 1, "Invalid aligner option: ${params.aligner}. Valid options: 'minimap2', 'graphmap2'"
        }
    }

    if (params.call_variants) {
        if (!params.skip_vc && params.variant_caller != 'medaka' && params.variant_caller != 'deepvariant' && params.variant_caller != 'pepper_margin_deepvariant') {
            exit 1, "Invalid variant caller option: ${params.variant_caller}. Valid options: 'medaka', 'deepvariant' or 'pepper_margin_deepvariant'"
        }
        if (!params.skip_sv && params.structural_variant_caller != 'sniffles' && params.structural_variant_caller != 'cutesv') {
            exit 1, "Invalid structural variant caller option: ${params.structural_variant_caller}. Valid options: 'sniffles', 'cutesv"
        }
        if (!params.skip_vc && params.enable_conda && params.variant_caller != 'medaka') {
            exit 1, "Conda environments cannot be used when using the deepvariant or pepper_margin_deepvariant tools. Valid options: 'docker', 'singularity'"
        }
    }

    if (!params.skip_quantification) {
        if (params.quantification_method != 'bambu' && params.quantification_method != 'stringtie2' && params.quantification_method != 'flair') {
            exit 1, "Invalid transcript quantification option: ${params.quantification_method}. Valid options: 'bambu', 'stringtie2', 'flair'"
        }
    }


    // Pre-download test-dataset to get files for '--input_path' parameter
    // Nextflow is unable to recursively download directories via HTTPS
    if (workflow.profile.contains('test') && !workflow.profile.contains('vc')) {
        if (!params.skip_modification_analysis) {
            if (!isOffline()) {
                GET_TEST_DATA ()
                GET_TEST_DATA.out.ch_input_dir_path
                    .set { ch_input_path }
            } else {
                exit 1, "NXF_OFFLINE=true or -offline has been set so cannot download and run any test dataset!"
            }
        } else {
            if (params.input_path) {
                ch_input_path = Channel.fromPath(params.input_path, checkIfExists: true)
            } else {
                ch_input_path = 'not_changed'
            }
        }
    } else {
        if (params.input_path) {
            ch_input_path = Channel.fromPath(params.input_path, checkIfExists: true)
        } else {
            ch_input_path = 'not_changed'
        }
    }
    /* PARAMETERS CHECKING OVER */
    /* ################################################################################## */


    
    /*
     * Create empty software versions channel to mix
     */
    ch_software_versions = Channel.empty()

    /*
     * SUBWORKFLOW: Read in samplesheet, validate and stage input files
     */
    INPUT_CHECK ( ch_input, ch_input_path )
        .set { ch_sample }

    ch_sample.view() // Debugging: View the sample informatio
    ch_sample.filter { sample -> sample[7] == 'ont' && sample[8] == 'drna' }
        .set { ch_ont_drna }
    ONT_DIRECTRNA_SUBWORKFLOW(ch_ont_drna, toolsConfig)

    // // ONT cDNA
    ch_sample.filter { sample -> sample[7] == 'ont' && sample[8] == 'cdna' }
        .set { ch_ont_cdna }
    ONT_CDNA_SUBWORKFLOW(ch_ont_cdna, toolsConfig)

    // PacBio cDNA
    // Check if there are any PacBio cDNA samples
    ch_sample
        .filter { it[7] == 'pacbio' && it[8] == 'cdna' }
        .set { ch_pacbio_cdna_valid }
    PACBIO_CDNA_SUBWORKFLOW(ch_pacbio_cdna_valid, toolsConfig)

    // Collect quantification outputs and run unified SQANTI3
    if (!params.skip_quantification && params.isoformqc_method == 'sqanti3') {
        // Combine SQANTI3 inputs from all subworkflows
        ch_sqanti_input = Channel.empty()
        ch_sqanti_input = ch_sqanti_input.mix(ONT_DIRECTRNA_SUBWORKFLOW.out.sqanti_input)
        ch_sqanti_input = ch_sqanti_input.mix(ONT_CDNA_SUBWORKFLOW.out.sqanti_input)  
        ch_sqanti_input = ch_sqanti_input.mix(PACBIO_CDNA_SUBWORKFLOW.out.sqanti_input)
        
        SQANTI3_UNIFIED(ch_sqanti_input, ch_sample)
        ch_software_versions = ch_software_versions.mix(SQANTI3_UNIFIED.out.versions)
    }

    // Collect all tuples into a list and count them
    //ch_pacbio_cdna_valid
    //    .collect()
    //     .map { it.size() }
    //     .set { ch_pacbio_cdna_count }

    // // View the count
    // ch_pacbio_cdna_count.view()

    // ch_pacbio_cdna_count.subscribe { count ->
    //     pacbio_count = count
    //     if (count > 0) {
    //         //PACBIO_CDNA_SUBWORKFLOW(ch_pacbio_cdna_valid)
    //   }

    //}


    /*
     * MODULE: Parse software version numbers
     */
    CUSTOM_DUMPSOFTWAREVERSIONS (
        ch_software_versions.unique().collectFile()
    )

    if (!params.skip_multiqc) {
        workflow_summary    = WorkflowIsolront.paramsSummaryMultiqc(workflow, summary_params)
        ch_workflow_summary = Channel.value(workflow_summary)

        // Initialize empty channels for MultiQC inputs that may not be available
        ch_fastqc_multiqc = Channel.empty()
        ch_samtools_multiqc = Channel.empty() 
        ch_featurecounts_gene_multiqc = Channel.empty()
        ch_featurecounts_transcript_multiqc = Channel.empty()

        // Collect QC outputs from subworkflows that have QC integration
        if (!params.skip_qc) {
            // Debug: View individual subworkflow outputs
            ONT_CDNA_SUBWORKFLOW.out.fastqc_multiqc.view { it -> println "DEBUG ONT_CDNA FastQC: ${it}" }
            ONT_DIRECTRNA_SUBWORKFLOW.out.fastqc_multiqc.view { it -> println "DEBUG ONT_DIRECTRNA FastQC: ${it}" }
            PACBIO_CDNA_SUBWORKFLOW.out.fastqc_multiqc.view { it -> println "DEBUG PACBIO_CDNA FastQC: ${it}" }
            
            // Collect QC outputs from all subworkflows - avoid ifEmpty which can cause issues
            ch_fastqc_multiqc = ONT_CDNA_SUBWORKFLOW.out.fastqc_multiqc
                .mix(ONT_DIRECTRNA_SUBWORKFLOW.out.fastqc_multiqc)
                .mix(PACBIO_CDNA_SUBWORKFLOW.out.fastqc_multiqc)
            
            // Debug: View mixed channel
            ch_fastqc_multiqc.view { it -> println "DEBUG MIXED FastQC: ${it}" }
            
            ch_samtools_multiqc = Channel.empty()
                .mix(ONT_CDNA_SUBWORKFLOW.out.samtools_multiqc.ifEmpty([]))
                .mix(ONT_DIRECTRNA_SUBWORKFLOW.out.samtools_multiqc.ifEmpty([]))
                .mix(PACBIO_CDNA_SUBWORKFLOW.out.samtools_multiqc.ifEmpty([]))
        }

        /*
         * MODULE: MultiQC
         */
        // Debug: View what's being collected for MultiQC
        ch_fastqc_multiqc.collect().view { it -> println "DEBUG MultiQC FastQC COLLECTED: ${it}" }
        
        MULTIQC (
        ch_multiqc_config,
        ch_multiqc_custom_config.collect().ifEmpty([]),
        ch_fastqc_multiqc.collect().ifEmpty([]),
        ch_samtools_multiqc.collect().ifEmpty([]),
        ch_featurecounts_gene_multiqc.ifEmpty([]),
        ch_featurecounts_transcript_multiqc.ifEmpty([]),
        CUSTOM_DUMPSOFTWAREVERSIONS.out.mqc_yml.collect(),
        ch_workflow_summary.collectFile(name: 'workflow_summary_mqc.yaml')
        )
    }
    }

////////////////////////////////////////////////////
/* --              COMPLETION EMAIL            -- */
////////////////////////////////////////////////////

workflow.onComplete {
    if (params.email) {
        NfcoreTemplate.email(workflow, params, summary_params, projectDir, log, multiqc_report)
        //Completion.email(workflow, params, params.summary_params, log, multiqc_report)
    }
//    Completion.summary(workflow, params, log)
    NfcoreTemplate.summary(workflow, params, log)
    if (params.hook_url) {
        NfcoreTemplate.IM_notification(workflow, params, summary_params, projectDir, log)
    }
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
