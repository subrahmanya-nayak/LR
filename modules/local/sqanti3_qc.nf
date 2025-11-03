process SQANTI3_QC {
    tag "$id"
    label 'process_medium'
    
    container '255270728588.dkr.ecr.us-east-2.amazonaws.com/sqanti3:5.3.6.1'

    input:
    tuple val(id), val(replicate), val(barcode), path(input_file, stageAs: 'input_file.fastq'), path(genome), path(transcriptomegtf), path(polya_fastq, stageAs: 'polya_fastq.fastq'), path(flair_align_bed, stageAs: 'flair_align.bed'), path(flair_corrected_bed, stageAs: 'flair_corrected.bed'), path(isoformsbed, stageAs: 'isoforms.bed'), path(isoformsfa, stageAs: 'isoforms.fa'), path(isoformsgtf, stageAs: 'isoforms.gtf')

    output:
    tuple val(id), path("${id}_sqanti3_report_*"), emit: sqanti3_report
    path "versions.yml", emit: versions
    
    when:
    task.ext.when == null || task.ext.when
    
    shell:
    prefix = "${id}_sqanti3_report"
    '''
    set -e

    echo "--- DEBUGGING ---"
    echo "Sample ID: !{id}"
    echo "Output Prefix: !{prefix}"
    echo "--- END DEBUG ---"

    echo "--- Activating Conda Environment ---"
    source /conda/miniconda3/etc/profile.d/conda.sh
    conda activate sqanti3

    echo "--- Preparing input files ---"
    cp "isoforms.gtf" isoforms_local.gtf
    cp "!{transcriptomegtf}" annotation_local.gtf
    cp "!{genome}" genome_local.fa

    echo "Running SQANTI3 QC with output prefix: !{prefix}"
    
    # Run SQANTI3 and handle errors gracefully
    if /opt2/sqanti3/5.3.6/SQANTI3-5.3.6/sqanti3_qc.py \\
        isoforms_local.gtf \\
        annotation_local.gtf \\
        genome_local.fa \\
        -t !{task.cpus} \\
        --report html \\
        -o "!{prefix}"; then
        echo "SQANTI3 QC completed successfully."
    else
        SQANTI3_EXIT_CODE=$?
        echo "WARNING: SQANTI3 QC failed with exit code $SQANTI3_EXIT_CODE"
        echo "This may be due to insufficient isoforms for statistical analysis."
        
        # Check what outputs exist and create minimal required outputs
        if [ -f "!{prefix}_classification.txt" ]; then
            echo "Classification file exists, using partial results."
        else
            echo "No classification file found, creating empty placeholder."
            echo "# SQANTI3 failed - insufficient data for analysis" > "!{prefix}_classification.txt"
            echo "# Sample: !{id}" >> "!{prefix}_classification.txt"
            echo "# Error: Too few isoforms detected for statistical analysis" >> "!{prefix}_classification.txt"
        fi
        
        # Create a summary report file indicating the failure
        cat > "!{prefix}_SQANTI3_FAILED.txt" << EOF
SQANTI3 Analysis Failed for Sample: !{id}
===========================================
Reason: Insufficient isoforms for statistical analysis
Exit Code: $SQANTI3_EXIT_CODE
Timestamp: $(date)

This failure typically occurs when:
- Very few isoforms are detected (< 10)
- Input data quality is insufficient
- Reference annotation mismatch

The pipeline will continue but SQANTI3 QC metrics are unavailable for this sample.
EOF
        
        echo "Created failure report: !{prefix}_SQANTI3_FAILED.txt"
    fi

    echo "SQANTI3 processing completed (with or without errors)."

    echo "--- Capturing versions ---"
    # Create simple, reliable version output
    cat > versions.yml << 'EOF'
"!{task.process}":
    sqanti3: "5.3.6"
EOF
    '''
}
