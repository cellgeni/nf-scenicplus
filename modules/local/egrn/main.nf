process EGRN {
    tag "${meta.id}_${is_extended ? 'extended' : 'direct'}"
    label 'process_high'

    publishDir "${params.outdir}/egrn", mode: 'copy'

    input:
    tuple val(meta), path(tf2g_adj), path(r2g_adj), path(cistromes)
    path cistarget_db
    val is_extended

    output:
    tuple val(meta), path("eRegulon_${is_extended ? 'extended' : 'direct'}.tsv"), emit: egrn

    script:
    def suffix            = is_extended ? 'extended' : 'direct'
    def is_extended_flag  = is_extended ? "--is_extended" : ""
    def top_r2g_per_region = params.top_n_regionTogenes_per_region
        ? "--top_n_regionTogenes_per_region ${params.top_n_regionTogenes_per_region}"
        : ""
    """
    mkdir -p tmp
    scenicplus grn_inference eGRN \\
        --TF_to_gene_adj_fname ${tf2g_adj} \\
        --region_to_gene_adj_fname ${r2g_adj} \\
        --cistromes_fname ${cistromes} \\
        --ranking_db_fname ${cistarget_db} \\
        --eRegulon_out_fname eRegulon_${suffix}.tsv \\
        --temp_dir \$(pwd)/tmp \\
        ${is_extended_flag} \\
        --order_regions_to_genes_by importance \\
        --order_TFs_to_genes_by importance \\
        --gsea_n_perm ${params.gsea_n_perm} \\
        --quantiles ${params.quantile_thresholds} \\
        --top_n_regionTogenes_per_gene ${params.top_n_regionTogenes_per_gene} \\
        ${top_r2g_per_region} \\
        --min_regions_per_gene 0 \\
        --rho_threshold ${params.rho_threshold} \\
        --min_target_genes ${params.min_target_genes} \\
        --n_cpu ${task.cpus} \\
        --seed ${params.seed}
    """
}
