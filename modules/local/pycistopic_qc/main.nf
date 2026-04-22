process PYCISTOPIC_QC {
    tag "${meta.id}_${meta.sample}"
    label 'process_low'

    publishDir "${params.outdir}/qc/${meta.sample}", mode: 'copy'

    input:
    tuple val(meta), path(fragments_tsv)
    path regions_bed
    path tss_bed

    output:
    tuple val(meta), path("${meta.sample}_qc"), emit: qc_dir

    script:
    """
    mkdir -p ${meta.sample}_qc
    pycistopic qc \\
        -f ${fragments_tsv} \\
        -r ${regions_bed} \\
        -t ${tss_bed} \\
        -o ${meta.sample}_qc/${meta.sample} \\
        --threads ${task.cpus}
    """
}
