/*
 * Unified SQANTI3 Quality Control Subworkflow
 * Handles both FLAIR and BAMBU outputs
 */

include { SQANTI3_SUBWORKFLOW_FLAIR } from './sqanti3_subworkflow_flair'
include { SQANTI3BAMBU_SUBWORKFLOW  } from './sqanti3bambu_subworkflow'

workflow SQANTI3_UNIFIED {
    take:
    ch_sqanti_input     // Standardized input from quantification
    ch_sample_info      // Sample metadata for BAMBU pathway
    
    main:
    ch_sqanti3_report = Channel.empty()
    ch_software_versions = Channel.empty()

    // Handle both FLAIR and BAMBU formatted inputs
    if (params.quantification_method == 'flair') {
        // FLAIR pathway - input format: [meta, collapse_info...]
        SQANTI3_SUBWORKFLOW_FLAIR(ch_sqanti_input)
        ch_sqanti3_report = SQANTI3_SUBWORKFLOW_FLAIR.out.ch_sqanti3_report
        ch_software_versions = ch_software_versions.mix(SQANTI3_SUBWORKFLOW_FLAIR.out.sqanti3_version)
        
    } else if (params.quantification_method == 'bambu') {
        // BAMBU pathway - input format: [meta, extended_gtf, ref_gtf, genome_fasta]
        SQANTI3BAMBU_SUBWORKFLOW(ch_sample_info, ch_sqanti_input)
        ch_sqanti3_report = SQANTI3BAMBU_SUBWORKFLOW.out.ch_sqanti3_report
        ch_software_versions = ch_software_versions.mix(SQANTI3BAMBU_SUBWORKFLOW.out.sqanti3_version)
    }
    
    emit:
    sqanti3_report = ch_sqanti3_report
    versions = ch_software_versions
}