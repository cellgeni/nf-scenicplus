process AUCCELL {
    tag "${meta.id}_${suffix}"
    label 'process_medium'

    publishDir "${params.outdir}/auccell", mode: 'copy'

    input:
    tuple val(meta), path(mudata), path(egrn)
    val suffix

    output:
    tuple val(meta), path("AUCell_${suffix}.h5mu"), emit: auc_mudata

    script:
    """
    scenicplus grn_inference AUCell \\
        --eRegulon_fname ${egrn} \\
        --multiome_mudata_fname ${mudata} \\
        --aucell_out_fname AUCell_${suffix}.h5mu \\
        --n_cpu ${task.cpus}
    """
}
