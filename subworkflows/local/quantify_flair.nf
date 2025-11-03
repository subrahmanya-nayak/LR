/*
 * Transcript Discovery and Quantification with FLAIR
 */

include { FLAIR_ALIGN } from '../../modules/local/flair_align'
include { FLAIR_CORRECT } from '../../modules/local/flair_correct'
include { FLAIR_COLLAPSE } from '../../modules/local/flair_collapse'
include { FLAIR_QUANTIFY } from '../../modules/local/flair_quantify'

workflow QUANTIFY_FLAIR {
    take:
    ch_flair_input
    toolsConfig

    main:
    // 1. Align with FLAIR
    FLAIR_ALIGN(ch_flair_input)

    // 2. Correct alignments with FLAIR passing id,genome,refgtf,polyaremovedfastq,alignedbed
    FLAIR_CORRECT(FLAIR_ALIGN.out.paired )

    // 3. Collapse corrected alignments with FLAIR
    FLAIR_COLLAPSE(FLAIR_CORRECT.out.paired, toolsConfig)

    // 4. Quantify transcripts with FLAIR
    FLAIR_QUANTIFY(FLAIR_COLLAPSE.out.collapse_paired)

    emit:
    flair_collapse_isoformsfa = FLAIR_COLLAPSE.out.flair_collapse_isoformsfa
    flair_collapse_isoformsbed = FLAIR_COLLAPSE.out.flair_collapse_isoformsbed
    flair_collapse_isoformsgtf = FLAIR_COLLAPSE.out.flair_collapse_isoformsgtf
    flair_collapse_forsqanti = FLAIR_COLLAPSE.out.collapse_paired
    flair_quantified_counts = FLAIR_QUANTIFY.out.flair_quantified_counts
    flair_quantifiedtpm = FLAIR_QUANTIFY.out.flair_quantified_tpm
    flairquantversions = FLAIR_QUANTIFY.out.versions
}

