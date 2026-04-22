process MOTIF_ENRICHMENT_DEM {
    tag "${meta.id}"
    label 'process_high'

    publishDir "${params.outdir}/motif_enrichment", mode: 'copy'

    input:
    tuple val(meta), path(region_sets)
    path dem_db
    tuple val(meta2), path(genome_annotation)

    output:
    tuple val(meta), path("dem_results.hdf5"), emit: results

    script:
    def motif_annot_arg       = params.motif_annotation
        ? "--path_to_motif_annotations ${params.motif_annotation}" : ""
    def max_bg_arg            = params.dem_max_bg_regions    ? "--max_bg_regions ${params.dem_max_bg_regions}"      : ""
    def balance_promoter_flag = params.dem_balance_promoters ? "--balance_number_of_promoters"                      : ""
    def genome_annot_arg      = params.dem_balance_promoters ? "--genome_annotation ${genome_annotation}"           : ""
    def motif_hit_arg         = params.dem_motif_hit_thr     ? "--motif_hit_thr ${params.dem_motif_hit_thr}"        : ""
    """
    mkdir -p tmp
    scenicplus grn_inference motif_enrichment_dem \\
        --region_set_folder ${region_sets} \\
        --dem_db_fname ${dem_db} \\
        --output_fname_dem_result dem_results.hdf5 \\
        --temp_dir \$(pwd)/tmp \\
        --species ${params.species_motif} \\
        --fraction_overlap_w_dem_database ${params.fraction_overlap_dem} \\
        ${max_bg_arg} \\
        ${genome_annot_arg} \\
        ${balance_promoter_flag} \\
        --promoter_space ${params.dem_promoter_space} \\
        --adjpval_thr ${params.dem_adjpval_thr} \\
        --log2fc_thr ${params.dem_log2fc_thr} \\
        --mean_fg_thr ${params.dem_mean_fg_thr} \\
        ${motif_hit_arg} \\
        ${motif_annot_arg} \\
        --annotation_version ${params.annotation_version} \\
        --motif_similarity_fdr ${params.motif_similarity_fdr} \\
        --orthologous_identity_threshold ${params.orthologous_identity_threshold} \\
        --annotations_to_use ${params.annotations_to_use} \\
        --seed ${params.dem_seed} \\
        --n_cpu ${task.cpus}
    """
}
