process TF_TO_GENE {
    tag "${meta.id}"
    label 'process_grn'

    publishDir "${params.outdir}/grn", mode: 'copy'

    input:
    tuple val(meta), path(mudata), path(tf_names)

    output:
    tuple val(meta), path("tf_to_gene_adj.tsv"), emit: adjacencies

    script:
    """
    mkdir -p tmp
    scenicplus grn_inference TF_to_gene \\
        --multiome_mudata_fname ${mudata} \\
        --tf_names ${tf_names} \\
        --temp_dir \$(pwd)/tmp \\
        --out_tf_to_gene_adjacencies tf_to_gene_adj.tsv \\
        --method ${params.tf_to_gene_method} \\
        --n_cpu ${task.cpus} \\
        --seed ${params.seed}
    """
}
