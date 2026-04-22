process PREPARE_GEX_ACC {
    tag "${meta.id}"
    label 'process_medium'

    publishDir "${params.outdir}/mudata", mode: 'copy'

    input:
    tuple val(meta), path(cistopic_obj)
    path rna_h5ad

    output:
    tuple val(meta), path("ACC_GEX.h5mu"), emit: mudata

    script:
    def is_not_multiome_flag = params.is_multiome           ? ""   : "--is_not_multiome"
    def no_raw_flag          = params.use_raw_for_gex        ? ""   : "--do_not_use_raw_for_GEX_anndata"
    def key_to_group_arg     = params.key_to_group_by        ? "--key_to_group_by '${params.key_to_group_by}'" : ""
    def nr_metacells_arg     = params.nr_metacells           ? "--nr_metacells ${params.nr_metacells}"          : ""
    """
    scenicplus prepare_data prepare_GEX_ACC \\
        --cisTopic_obj_fname ${cistopic_obj} \\
        --GEX_anndata_fname ${rna_h5ad} \\
        --out_file ACC_GEX.h5mu \\
        ${is_not_multiome_flag} \\
        ${no_raw_flag} \\
        --bc_transform_func "${params.bc_transform_func}" \\
        ${key_to_group_arg} \\
        ${nr_metacells_arg} \\
        --nr_cells_per_metacells ${params.nr_cells_per_metacells}
    """
}
