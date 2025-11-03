/*
 * Transcript Discovery and Quantification with FLAIR
 */

include { FLAIR_ALIGN_CDNAONT } from '../../modules/local/flair_align_cdnaont'
include { FLAIR_CORRECT_CDNAONT } from '../../modules/local/flair_correct_cdnaont'
include { FLAIR_COLLAPSE_CDNAONT } from '../../modules/local/flair_collapse_cdnaont'
include { FLAIR_QUANTIFY_CDNAONT } from '../../modules/local/flair_quantify_cdnaont'

workflow QUANTIFY_FLAIR_CDNAONT {
    take:
    ch_flair_input
    toolsConfig

    main:
    // 1. Align with FLAIR
    FLAIR_ALIGN_CDNAONT(ch_flair_input)

    // 2. Correct alignments with FLAIR passing id,genome,refgtf,polyaremovedfastq,alignedbed
    FLAIR_CORRECT_CDNAONT(FLAIR_ALIGN_CDNAONT.out.paired )

    // 3. Collapse corrected alignments with FLAIR
    FLAIR_COLLAPSE_CDNAONT(FLAIR_CORRECT_CDNAONT.out.paired, toolsConfig)

    // 4. Quantify transcripts with FLAIR
    FLAIR_QUANTIFY_CDNAONT(FLAIR_COLLAPSE_CDNAONT.out.collapse_paired)

    emit:
    flair_collapse_isoformsfa = FLAIR_COLLAPSE_CDNAONT.out.flair_collapse_isoformsfa
    flair_collapse_isoformsbed = FLAIR_COLLAPSE_CDNAONT.out.flair_collapse_isoformsbed
    flair_collapse_isoformsgtf = FLAIR_COLLAPSE_CDNAONT.out.flair_collapse_isoformsgtf
    flair_collapse_forsqanti = FLAIR_COLLAPSE_CDNAONT.out.collapse_paired
    flair_quantified_counts = FLAIR_QUANTIFY_CDNAONT.out.flair_quantified_counts
    flair_quantifiedtpm = FLAIR_QUANTIFY_CDNAONT.out.flair_quantified_tpm
    flairquantversions = FLAIR_QUANTIFY_CDNAONT.out.versions
}

