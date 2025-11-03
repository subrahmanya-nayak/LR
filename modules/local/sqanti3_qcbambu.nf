process SQANTI3_QC {
    tag "$meta.id"
    label 'process_medium'

    input:
    tuple val(meta)
    path newisoformgtf
    path refgtf
    path ref_genome

    output:
    tuple val(meta), path("*"), emit: sqanti3_report
    path "versions.yml", emit: versions
    when:
    task.ext.when == null || task.ext.when
    script:
    """
    source /home/l075178/progs/miniforge3/bin/activate sqanti3newv54
    echo "Conda environment: \$(conda info --envs | grep '*' | awk '{print \$1}')"
    if [ -L $newisoformgtf ]; then
        cp $newisoformgtf newisoformgtf_copy.gtf
        rm $newisoformgtf
    fi
    if [ -L $refgtf ]; then
        cp $refgtf refgtf_copy.gtf
        rm $refgtf
    fi
    if [ -L $ref_genome ]; then
        cp $ref_genome ref_genome_copy.fa
        rm $ref_genome
    fi
    python /home/l075178/progs/release_sqanti3/sqanti3_qc.py --isoforms newisoformgtf_copy.gtf  --refGTF refgtf_copy.gtf --refFasta ref_genome_copy.fa -t 48 --report html -o ${meta.id}_sqanti3_report  
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        sqanti3: \$(sqanti3_qc.py --version 2>&1)
    END_VERSIONS
    """
}
