# Long-Read RNA-Seq Pipeline

A modular, scalable, and reproducible Nextflow DSL2 pipeline for analyzing long-read RNA-seq data from PacBio and Oxford Nanopore (ONT) platforms.  
Supports demultiplexing, QC, alignment, isoform discovery, quantification, and reporting.

---

## Features

- Supports PacBio and ONT (Direct RNA & cDNA)
- Modular subworkflows for each platform and library type
- Demultiplexing, QC, adapter trimming, and contaminant removal
- Isoform discovery and quantification (FLAIR, StringTie, Bambu, etc.)
- Differential expression and RNA modification analysis
- MultiQC and software version reporting
- Highly configurable via `params` and sample sheet

---

## Workflow Overview

- **INPUT_CHECK:** Validates and stages input files
- **Subworkflows:**
  - ONT Direct RNA
  - ONT cDNA
  - PacBio cDNA

---

## Example Sample Sheet

```csv
group,replicate,barcode,input_file,fasta,gtf,platform,librarytype,shortread
Sample1,1,,ENCFF455RXJ_barcode1000_reads.fastq,genome.fasta,transcript.gtf,pacbio,cdna,/full/path/to/shortreadSJ.out.tab
Sample2,1,,ENCFF455RXJ_barcode1000_reads.fastq,genome.fasta,transcript.gtf,pacbio,cdna,/full/path/to/shortreadSJ.out.tab
Sample3,1,,input1.fastq,genome.fasta,transcript.gtf,ont,drna,/full/path/to/shortreadSJ.out.tab
Sample4,1,,input2.fastq,genome.fasta,transcript.gtf,ont,drna,/full/path/to/shortreadSJ.out.tab
Sample5,1,,input3.fastq,genome.fasta,transcript.gtf,ont,drna,/full/path/to/shortreadSJ.out.tab
Sample6,1,,ENCFF180OMN_cdna10000.fastq,genome.fasta,transcript.gtf,ont,cdna,/full/path/to/shortreadSJ.out.tab
```

---

## Key Modules & Processes

- **QCAT:** Demultiplexing ONT reads
- **NANOLYSE:** DNA contaminant removal
- **UNZIP_FASTQ:** Unzipping fastq files
- **CHOPPER / CUTADAPT_POLYA:** Trimming and PolyA removal
- **FLAIR_ALIGN_PACBIO / FLAIR_CORRECT_PACBIO:** PacBio alignment and correction
- **FLAIR_QUANTIFY_CDNAONT:** Isoform quantification for ONT cDNA
- **MULTIQC:** Aggregated QC reporting

---

## Quantification for ONT cDNA

The process **FLAIR_QUANTIFY_CDNAONT** performs isoform quantification for ONT cDNA samples using FLAIR:

**Input:**
- Metadata, genome, transcriptome GTF, polya_fastq, flair_align_bed, flair_corrected_bed, isoforms_bed, isoforms_fa, isoforms_gtf

**Output:**
- `${meta.id}_flairQuantified.counts.tsv`
- `${meta.id}_flairQuantified.tpm.tsv`
- `versions.yml`


---

## Usage

### 1. Install Nextflow

```bash
curl -s https://get.nextflow.io | bash
```

### 2. Prepare your sample sheet

Edit your sample sheet (CSV) as shown above.

### 3. Run the pipeline

```bash
nextflow run /lrlhps/scratch/l075178/test/nf-lly-LR-RNAseq --input samplesheet.csv -c nextflow.config -profile singularity \
  --skip_alignment --skip_bigbed --skip_bigwig --skip_nanoplot --skip_fastqc --skip_demultiplexing \
  --skip_fusion_analysis --quantification_method flair --skip_differential_analysis --skip_multiqc \
  -with-trace -with-report -with-dag --skip_unzip --skip_chopper --skip_cutadapt_polya -resume
```

---

## Command Line Flags

| Flag                             | Description                                                                                   |
|-----------------------------------|----------------------------------------------------------------------------------------------|
| `--input`                        | Path to your sample sheet CSV                                                                |
| `-c nextflow.config`             | Use a custom Nextflow config file                                                            |
| `-profile singularity`           | Use the Singularity container profile                                                        |
| `--skip_alignment`               | Skip the alignment step (e.g., minimap2, graphmap2, flair align)                             |
| `--skip_bigbed`                  | Skip BigBed file generation                                                                  |
| `--skip_bigwig`                  | Skip BigWig file generation                                                                  |
| `--skip_nanoplot`                | Skip NanoPlot QC                                                                             |
| `--skip_fastqc`                  | Skip FastQC QC                                                                               |
| `--skip_demultiplexing`          | Skip demultiplexing (e.g., QCAT)                                                             |
| `--skip_fusion_analysis`         | Skip RNA fusion analysis (e.g., JAFFAL)                                                      |
| `--quantification_method`        | Choose quantification method (`flair`, `stringtie`, etc.)                                    |
| `--skip_differential_analysis`   | Skip differential expression analysis (e.g., DESeq2, DEXSeq)                                 |
| `--flair_quantify_manifestfile`  | Provide a custom manifest file for FLAIR quantification                                      |
| `--skip_multiqc`                 | Skip MultiQC report generation                                                               |
| `-with-trace`                    | Output a trace file for workflow execution                                                   |
| `-with-report`                   | Output an HTML report for workflow execution                                                 |
| `-with-dag`                      | Output a DAG (graph) of the workflow                                                        |
| `--skip_unzip`                   | Skip unzipping of FASTQ files                                                                |
| `--skip_chopper`                 | Skip chopper trimming                                                                        |
| `--skip_cutadapt_polya`          | Skip PolyA trimming with Cutadapt                                                            |
| `-resume`                        | Resume from the last successful run (cached results)                                         |

---

## Table of Workflows, Subworkflows, and Processes

| Workflow                | Subworkflow                        | Process                       |
|-------------------------|------------------------------------|-------------------------------|
| ISOLRONT                | ONT_DIRECTRNA_SUBWORKFLOW          | QCAT                          |
|                         | ONT_CDNA_SUBWORKFLOW               | GET_NANOLYSE_FASTA            |
|                         | PACBIO_CDNA_SUBWORKFLOW            | UNZIP_FASTQ                   |
|                         | INPUT_CHECK                        | CUTADAPT_POLYA                |
|                         | PREPARE_GENOME                     | CHOPPER                       |
|                         | QCFASTQ_NANOPLOT_FASTQC            | MULTIQC                       |
|                         | ALIGN_GRAPHMAP2                    | FLAIR_ALIGN_PACBIO            |
|                         | ALIGN_MINIMAP2                     | FLAIR_CORRECT_PACBIO          |
|                         | QUANTIFY_FLAIR                     | FLAIR_QUANTIFY_CDNAONT        |
|                         | QUANTIFY_FLAIR_PACBIO              |                               |
|                         | SQANTI3_SUBWORKFLOW                |                               |
|                         | SQANTI3_SUBWORKFLOW_FLAIR          |                               |
|                         | SQANTI3BAMBU_SUBWORKFLOW           |                               |
|                         | DIFFERENTIAL_DESEQ2_DEXSEQ         |                               |
|                         | RNA_MODIFICATION_XPORE_M6ANET      |                               |
|                         | RNA_FUSIONS_JAFFAL                 |                               |
|                         | CONCAT_FASTQS                      |                               |
|                         | CUSTOM_DUMPSOFTWAREVERSIONS        |                               |

---

## Output

- Aligned BAM/BED files
- Isoform quantification tables (`*.counts.tsv`, `*.tpm.tsv`)
- QC reports (MultiQC)
- Software version logs

---

## Extending

- Add new modules in `modules/local/`
- Add or modify subworkflows in `subworkflows/local/`
- Update the main workflow in `workflows/isolront.nf`

---

## Citation

If you use this pipeline, please cite [Nextflow](https://www.nextflow.io/) and the relevant tool authors.

---

## License

MIT (or your license here)

---

## Questions?

Open an issue or contact the pipeline maintainers.

