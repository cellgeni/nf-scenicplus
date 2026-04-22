process MOTIF_ENRICHMENT_CISTARGET {
    tag "${meta.id}"
    label 'process_high'

    publishDir "${params.outdir}/motif_enrichment", mode: 'copy'

    input:
    tuple val(meta), path(region_sets)
    path cistarget_db

    output:
    tuple val(meta), path("ctx_results.hdf5"), emit: results

    script:
    def motif_annot_arg = params.motif_annotation
        ? "--path_to_motif_annotations ${params.motif_annotation}"
        : ""
    """
    mkdir -p tmp
    scenicplus grn_inference motif_enrichment_cistarget \\
        --region_set_folder ${region_sets} \\
        --cistarget_db_fname ${cistarget_db} \\
        --output_fname_cistarget_result ctx_results.hdf5 \\
        --temp_dir \$(pwd)/tmp \\
        --species ${params.species_motif} \\
        --fr_overlap_w_ctx_db ${params.fraction_overlap_ctx} \\
        --auc_threshold ${params.auc_threshold} \\
        --nes_threshold ${params.nes_threshold} \\
        --rank_threshold ${params.rank_threshold} \\
        ${motif_annot_arg} \\
        --annotation_version ${params.annotation_version} \\
        --motif_similarity_fdr ${params.motif_similarity_fdr} \\
        --orthologous_identity_threshold ${params.orthologous_identity_threshold} \\
        --annotations_to_use ${params.annotations_to_use} \\
        --n_cpu ${task.cpus}
    """
}
