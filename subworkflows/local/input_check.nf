/*
 * Check input samplesheet and get read channels
 */

include { SAMPLESHEET_CHECK } from '../../modules/local/samplesheet_check'



workflow INPUT_CHECK {
    take:
    samplesheet
    input_path

    main:
    ch_sample = SAMPLESHEET_CHECK(samplesheet, input_path)
        .csv
        .splitCsv(header:true, sep:',')
        .map { get_sample_info(it) }
    ch_sample.view(tuple -> println "MESSAGE: ${tuple}") // Debugging: View the sample information
    emit:
    ch_sample // [ meta, group, replicate, barcode, input_file, fasta, gtf, platform, librarytype, shortread ]
}

def get_sample_info(LinkedHashMap sample) {
    def meta = [:]
    meta.id  = sample.metainfo
    // Check if input file and gtf file exists

    def input_file = sample.input_file ? file(sample.input_file, checkIfExists: true) : null
    def fasta      = sample.fasta      ? file(sample.fasta, checkIfExists: true)      : null
    def gtf        = sample.gtf        ? file(sample.gtf, checkIfExists: true)        : null
    def shortread = sample.shortread ? file(sample.shortread, checkIfExists: true) : null


    return [ meta, sample.group, sample.replicate, sample.barcode, input_file, fasta, gtf, sample.platform, sample.librarytype, shortread ]
}
