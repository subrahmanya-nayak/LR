/*
 * Transcript Discovery and Quantification with FLAIR
 */

include { FLAIR_ALIGN_PACBIO } from '../../modules/local/flair_align_pacbio'
include { FLAIR_CORRECT_PACBIO } from '../../modules/local/flair_correct_pacbio'
include { FLAIR_COLLAPSE_PACBIO } from '../../modules/local/flair_collapse_pacbio'
include { FLAIR_QUANTIFY_PACBIO } from '../../modules/local/flair_quantify_pacbio'

workflow QUANTIFY_FLAIR_PACBIO {
    take:
    ch_flair_input
    toolsConfig

    main:
    // 1. Align with FLAIR
    FLAIR_ALIGN_PACBIO(ch_flair_input)

    // 2. Correct alignments with FLAIR passing id,genome,refgtf,polyaremovedfastq,alignedbed
    FLAIR_CORRECT_PACBIO(FLAIR_ALIGN_PACBIO.out.paired )

    // 3. Collapse corrected alignments with FLAIR
    FLAIR_COLLAPSE_PACBIO(FLAIR_CORRECT_PACBIO.out.paired, toolsConfig)

    // 4. Quantify transcripts with FLAIR
    FLAIR_QUANTIFY_PACBIO(FLAIR_COLLAPSE_PACBIO.out.collapse_paired)

    emit:
    flair_collapse_isoformsfa = FLAIR_COLLAPSE_PACBIO.out.flair_collapse_isoformsfa
    flair_collapse_isoformsbed = FLAIR_COLLAPSE_PACBIO.out.flair_collapse_isoformsbed
    flair_collapse_isoformsgtf = FLAIR_COLLAPSE_PACBIO.out.flair_collapse_isoformsgtf
    flair_collapse_forsqanti = FLAIR_COLLAPSE_PACBIO.out.collapse_paired
    flair_quantified_counts = FLAIR_QUANTIFY_PACBIO.out.flair_quantified_counts
    flair_quantifiedtpm = FLAIR_QUANTIFY_PACBIO.out.flair_quantified_tpm
    flairquantversions = FLAIR_QUANTIFY_PACBIO.out.versions
}

