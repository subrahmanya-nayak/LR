/*
 * Unified Transcript Quantification Subworkflow
 * Supports both FLAIR and BAMBU quantification methods
 */

include { QUANTIFY_FLAIR           } from './quantify_flair'
include { QUANTIFY_FLAIR_CDNAONT   } from './quantify_flair_cdnaont'
include { QUANTIFY_FLAIR_PACBIO    } from './quantify_flair_pacbio'
include { BAMBU                    } from '../../modules/local/bambu'
include { BAM_SORT_INDEX_SAMTOOLS  } from './bam_sort_index_samtools'
include { MINIMAP2_INDEX           } from '../../modules/local/minimap2_index'
include { MINIMAP2_ALIGN           } from '../../modules/local/minimap2_align'

workflow QUANTIFY_TRANSCRIPTS {
    take:
    ch_samples          // [meta, genome_fasta, ref_gtf, input_data, platform, librarytype, ...]
    ch_alignments       // [meta, bam_file] (for BAMBU) - optional, can be empty
    toolsConfig         // YAML configuration

    main:
    ch_software_versions = Channel.empty()
    
    // Initialize output channels
    ch_transcript_counts = Channel.empty()
    ch_gene_counts = Channel.empty()
    ch_extended_gtf = Channel.empty()
    ch_sqanti_input = Channel.empty()

    if (params.quantification_method == 'flair') {
        // Route to appropriate FLAIR subworkflow based on platform and library type
        ch_samples
            .branch {
                ont_drna: it[4] == 'ont' && it[5] == 'drna'
                ont_cdna: it[4] == 'ont' && it[5] == 'cdna'
                pacbio_cdna: it[4] == 'pacbio' && it[5] == 'cdna'
            }
            .set { ch_samples_branched }

        // ONT Direct RNA samples
        ch_samples_branched.ont_drna
            .map { meta, genome_fasta, ref_gtf, input_data, platform, librarytype, shortread ->
                [meta, genome_fasta, ref_gtf, input_data, shortread]
            }
            .set { ch_ont_drna_input }
        
        QUANTIFY_FLAIR(ch_ont_drna_input, toolsConfig)
        ch_transcript_counts = ch_transcript_counts.mix(QUANTIFY_FLAIR.out.flair_quantified_counts)
        ch_extended_gtf = ch_extended_gtf.mix(QUANTIFY_FLAIR.out.flair_collapse_isoformsgtf)
        ch_sqanti_input = ch_sqanti_input.mix(QUANTIFY_FLAIR.out.flair_collapse_forsqanti)
        ch_software_versions = ch_software_versions.mix(QUANTIFY_FLAIR.out.flairquantversions)

        // ONT cDNA samples
        ch_samples_branched.ont_cdna
            .map { meta, genome_fasta, ref_gtf, input_data, platform, librarytype, shortread ->
                [meta, genome_fasta, ref_gtf, input_data, shortread]
            }
            .set { ch_ont_cdna_input }
        
        QUANTIFY_FLAIR_CDNAONT(ch_ont_cdna_input, toolsConfig)
        ch_transcript_counts = ch_transcript_counts.mix(QUANTIFY_FLAIR_CDNAONT.out.flair_quantified_counts)
        ch_extended_gtf = ch_extended_gtf.mix(QUANTIFY_FLAIR_CDNAONT.out.flair_collapse_isoformsgtf)
        ch_sqanti_input = ch_sqanti_input.mix(QUANTIFY_FLAIR_CDNAONT.out.flair_collapse_forsqanti)
        ch_software_versions = ch_software_versions.mix(QUANTIFY_FLAIR_CDNAONT.out.flairquantversions)

        // PacBio cDNA samples
        ch_samples_branched.pacbio_cdna
            .map { meta, genome_fasta, ref_gtf, input_data, platform, librarytype, shortread ->
                [meta, genome_fasta, ref_gtf, input_data, shortread]
            }
            .set { ch_pacbio_cdna_input }
        
        QUANTIFY_FLAIR_PACBIO(ch_pacbio_cdna_input, toolsConfig)
        ch_transcript_counts = ch_transcript_counts.mix(QUANTIFY_FLAIR_PACBIO.out.flair_quantified_counts)
        ch_extended_gtf = ch_extended_gtf.mix(QUANTIFY_FLAIR_PACBIO.out.flair_collapse_isoformsgtf)
        ch_sqanti_input = ch_sqanti_input.mix(QUANTIFY_FLAIR_PACBIO.out.flair_collapse_forsqanti)
        ch_software_versions = ch_software_versions.mix(QUANTIFY_FLAIR_PACBIO.out.flairquantversions)

    } else if (params.quantification_method == 'bambu') {
        // BAMBU pathway: Create BAM files using minimap2, then run BAMBU
        
        // Step 1: Prepare reference files for indexing (one per unique fasta/gtf combination)
        ch_samples
            .map { meta, genome_fasta, ref_gtf, input_data, platform, librarytype, shortread ->
                [genome_fasta, ref_gtf]  // Extract unique reference combinations
            }
            .unique()
            .map { genome_fasta, ref_gtf ->
                // Create input for MINIMAP2_INDEX: [fasta, sizes, gtf, bed, is_transcripts, annotation_str]
                [genome_fasta, file("${genome_fasta}.fai", checkIfExists: false), ref_gtf, null, false, "bambu"]
            }
            .set { ch_reference_for_index }
        
        MINIMAP2_INDEX(ch_reference_for_index)
        
        // Step 2: Create sample-specific alignment inputs
        // Use annotation_str as stable key (doesn't change between input/output)
        ch_samples
            .map { meta, genome_fasta, ref_gtf, input_data, platform, librarytype, shortread ->
                ["bambu", meta, input_data, genome_fasta, ref_gtf]  // Key by annotation_str, keep sample data
            }
            .set { ch_samples_keyed }
        
        MINIMAP2_INDEX.out.index
            .map { fasta, sizes, gtf, bed, is_transcripts, index, annotation_str ->
                [annotation_str, [fasta, sizes, gtf, bed, is_transcripts, index]]  // Key by annotation_str
            }
            .set { ch_index_keyed }
        
        // Join samples with their corresponding index using stable annotation_str key
        ch_samples_keyed
            .join(ch_index_keyed)
            .map { annotation_str, sample_meta, sample_fastq, sample_fasta, sample_gtf, index_data ->
                def (index_fasta, sizes, gtf, bed, is_transcripts, index) = index_data
                // Create MINIMAP2_ALIGN input: [meta, fastq, fasta, sizes, gtf, bed, is_transcripts, index]
                [sample_meta, sample_fastq, index_fasta, sizes, gtf, bed, is_transcripts, index]
            }
            .set { ch_align_input }
        
        MINIMAP2_ALIGN(ch_align_input)
        
        // Step 3: Sort and index BAM files - prepare reference fasta channel
        ch_reference_for_index
            .map { fasta, sizes, gtf, bed, is_transcripts, annotation_str ->
                fasta  // Extract just the fasta file
            }
            .set { ch_fasta_for_sort }
        
        BAM_SORT_INDEX_SAMTOOLS(MINIMAP2_ALIGN.out.align_sam, params.call_variants, ch_fasta_for_sort)
        
        ch_bam_files = BAM_SORT_INDEX_SAMTOOLS.out.sortbam
        ch_software_versions = ch_software_versions.mix(MINIMAP2_INDEX.out.versions)
        ch_software_versions = ch_software_versions.mix(MINIMAP2_ALIGN.out.versions)
        ch_software_versions = ch_software_versions.mix(BAM_SORT_INDEX_SAMTOOLS.out.samtools_versions)

        // Step 4: Prepare BAMBU input - reference files and collected BAM files
        ch_reference_for_index
            .map { fasta, sizes, gtf, bed, is_transcripts, annotation_str ->
                [fasta, gtf]  // Extract fasta and gtf for BAMBU
            }
            .first()  // Take first reference (assuming single reference)
            .set { ch_bambu_ref }

        ch_bam_files
            .map { meta, element1, element2, bam_file, bai_file ->  
                bam_file  // Extract the BAM file (4th element)
            }
            .collect()
            .set { ch_collected_bams }

        BAMBU(ch_bambu_ref, ch_collected_bams)
        
        // Format BAMBU outputs to match FLAIR structure
        ch_gene_counts = BAMBU.out.ch_gene_counts
        ch_transcript_counts = BAMBU.out.ch_transcript_counts
        ch_extended_gtf = BAMBU.out.ch_extended_gtf
        
        // For SQANTI3, prepare input in format expected by SQANTI3BAMBU_SUBWORKFLOW
        ch_samples
            .map { meta, genome_fasta, ref_gtf, input_data, platform, librarytype, shortread ->
                [meta, genome_fasta, ref_gtf]
            }
            .combine(ch_extended_gtf)
            .map { meta, genome_fasta, ref_gtf, extended_gtf_file ->
                [meta, extended_gtf_file, ref_gtf, genome_fasta]
            }
            .set { ch_sqanti_input }
        
        ch_software_versions = ch_software_versions.mix(BAMBU.out.versions)
    }

    emit:
    transcript_counts    = ch_transcript_counts     // Transcript quantification
    gene_counts         = ch_gene_counts           // Gene quantification (BAMBU only)
    extended_gtf        = ch_extended_gtf          // Novel isoform annotations
    sqanti_input       = ch_sqanti_input          // Formatted for SQANTI3 (platform-agnostic)
    versions           = ch_software_versions      // Software versions
}