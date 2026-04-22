process CREATE_SCPLUS_MUDATA {
    tag "${meta.id}"
    label 'process_low'

    publishDir "${params.outdir}", mode: 'copy'

    input:
    tuple val(meta), path(mudata), path(auc_direct), path(auc_extended), path(egrn_direct), path(egrn_extended)

    output:
    tuple val(meta), path("scplusmdata.h5mu"), emit: scplus_mudata

    script:
    """
    scenicplus grn_inference create_scplus_mudata \\
        --multiome_mudata_fname ${mudata} \\
        --e_regulon_auc_direct_mudata_fname ${auc_direct} \\
        --e_regulon_auc_extended_mudata_fname ${auc_extended} \\
        --e_regulon_metadata_direct_fname ${egrn_direct} \\
        --e_regulon_metadata_extended_fname ${egrn_extended} \\
        --out_file scplusmdata.h5mu
    """
}
