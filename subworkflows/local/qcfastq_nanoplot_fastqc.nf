/*
 * FastQ QC with NanoPlot and fastqc
 */

include { NANOPLOT     } from '../../modules/nf-core/nanoplot/main'
include { FASTQC       } from '../../modules/nf-core/fastqc/main'

workflow QCFASTQ_NANOPLOT_FASTQC {
    take:
    ch_fastq
    skip_nanoplot
    skip_fastqc

    main:
    ch_fastq
        .map { ch -> [ ch[0], ch[1] ] }
        .set { ch_fastq }

    /*
     * FastQ QC using NanoPlot
     */
    nanoplot_png     = Channel.empty()
    nanoplot_html    = Channel.empty()
    nanoplot_txt     = Channel.empty()
    nanoplot_log     = Channel.empty()
    nanoplot_version = Channel.empty()
    if (!skip_nanoplot){
        NANOPLOT ( ch_fastq )
        //nanoplot_png     = NANOPLOT.out.png
        nanoplot_html    = NANOPLOT.out.html
        nanoplot_txt     = NANOPLOT.out.txt
        nanoplot_log     = NANOPLOT.out.log
        nanoplot_version = NANOPLOT.out.versions
    }

    /*
     * FastQ QC using FASTQC
     */
    fastqc_zip     = Channel.empty()
    fastqc_html    = Channel.empty()
    fastqc_multiqc = Channel.empty()
    fastqc_version = Channel.empty()
    if (!skip_fastqc){
        FASTQC ( ch_fastq )
        fastqc_zip     = FASTQC.out.zip
        fastqc_html    = FASTQC.out.html
        
        // Debug: View FastQC outputs
        fastqc_zip.view { it -> println "DEBUG FastQC ZIP: ${it}" }
        fastqc_html.view { it -> println "DEBUG FastQC HTML: ${it}" }
        
        fastqc_zip
            .map { it -> it[1] }
            .set { fastqc_zip_only }
        fastqc_html
            .map { it -> it[1] }
            .set { fastqc_html_only }
            
        // Debug: View extracted files
        fastqc_zip_only.view { it -> println "DEBUG FastQC ZIP ONLY: ${it}" }
        fastqc_html_only.view { it -> println "DEBUG FastQC HTML ONLY: ${it}" }
        
        fastqc_zip_only.mix(fastqc_html_only).set { fastqc_multiqc }
        
        // Debug: View final multiqc channel
        fastqc_multiqc.view { it -> println "DEBUG FastQC MULTIQC: ${it}" }
//       fastqc_version = FASTQC.out.versions
    }

    emit:
    nanoplot_png
    nanoplot_html
    nanoplot_txt
    nanoplot_log
    nanoplot_version

    fastqc_zip
    fastqc_html
    fastqc_version
    fastqc_multiqc
}
