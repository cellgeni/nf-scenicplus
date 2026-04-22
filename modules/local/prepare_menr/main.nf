process PREPARE_MENR {
    tag "${meta.id}"
    label 'process_low'

    publishDir "${params.outdir}/cistromes", mode: 'copy'

    input:
    tuple val(meta), path(ctx_results), path(dem_results)
    tuple val(meta2), path(mudata)

    output:
    tuple val(meta), path("cistromes_direct.h5ad"),   emit: cistromes_direct
    tuple val(meta), path("cistromes_extended.h5ad"), emit: cistromes_extended
    tuple val(meta), path("tf_names.txt"),             emit: tf_names

    script:
    """
    scenicplus prepare_data prepare_menr \\
        --paths_to_motif_enrichment_results ${ctx_results} ${dem_results} \\
        --multiome_mudata_fname ${mudata} \\
        --out_file_direct_annotation cistromes_direct.h5ad \\
        --out_file_extended_annotation cistromes_extended.h5ad \\
        --out_file_tf_names tf_names.txt \\
        --direct_annotation ${params.direct_annotation} \\
        --extended_annotation ${params.extended_annotation}
    """
}
