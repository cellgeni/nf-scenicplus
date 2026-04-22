process REGION_TO_GENE {
    tag "${meta.id}"
    label 'process_grn'

    publishDir "${params.outdir}/grn", mode: 'copy'

    input:
    tuple val(meta), path(mudata), path(search_space)

    output:
    tuple val(meta), path("region_to_gene_adj.tsv"), emit: adjacencies

    script:
    def mask_flag = params.mask_expr_dropout ? "--mask_expr_dropout" : ""
    """
    mkdir -p tmp
    scenicplus grn_inference region_to_gene \\
        --multiome_mudata_fname ${mudata} \\
        --search_space_fname ${search_space} \\
        --temp_dir \$(pwd)/tmp \\
        --out_region_to_gene_adjacencies region_to_gene_adj.tsv \\
        --importance_scoring_method ${params.region_to_gene_importance_method} \\
        --correlation_scoring_method ${params.region_to_gene_correlation_method} \\
        ${mask_flag} \\
        --n_cpu ${task.cpus}
    """
}
