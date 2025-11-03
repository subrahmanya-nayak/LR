include { SQANTI3BAMBU_QC } from '../../modules/local/sqanti3bambu_qc'

workflow SQANTI3BAMBU_SUBWORKFLOW {
    take:
    ch_sample        // Sample information from main workflow 
    ch_sqanti_input  // From QUANTIFY_TRANSCRIPTS: [meta, extended_gtf, ref_gtf, genome_fasta]
    
    main:
    // Debug what we're receiving (remove for production)
    ch_sample.view { "SQANTI3BAMBU DEBUG - ch_sample: $it" }
    ch_sqanti_input.view { "SQANTI3BAMBU DEBUG - ch_sqanti_input: $it" }
    
    // ch_sqanti_input should be: [meta, extended_gtf, ref_gtf, genome_fasta]
    // We need to extract: val(meta), path(extended_gtf), path(ref_gtf), path(genome_fasta)
    
    ch_sqanti_input
        .map { meta, extended_gtf, ref_gtf, genome_fasta ->
            println "DEBUG - Processing: meta=${meta}, extended_gtf=${extended_gtf}, ref_gtf=${ref_gtf}, genome_fasta=${genome_fasta}"
            return tuple(meta, extended_gtf, ref_gtf, genome_fasta)
        }
        .view { "SQANTI3BAMBU DEBUG - Mapped for QC: $it" }
        .set { ch_for_qc }
    
    // Call SQANTI3BAMBU_QC with proper tuple structure
    SQANTI3BAMBU_QC(ch_for_qc)
    ch_sqanti3_report = SQANTI3BAMBU_QC.out.sqanti3_report
    sqanti3_version = SQANTI3BAMBU_QC.out.versions
    
    emit:
    ch_sqanti3_report
    sqanti3_version
}