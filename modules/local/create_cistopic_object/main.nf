process CREATE_CISTOPIC_OBJECT {
    tag "${meta.id}"
    label 'process_medium'

    publishDir "${params.outdir}/cistopic", mode: 'copy'

    input:
    tuple val(meta), path(peak_h5ad)
    path rna_h5ad

    output:
    tuple val(meta), path("cistopic_obj.pkl"), emit: cistopic_obj

    script:
    """
    mkdir -p tmp
    create_cistopic_object.py \\
        --peak_h5ad ${peak_h5ad} \\
        --rna_h5ad ${rna_h5ad} \\
        --sample_id_col ${params.sample_id_col} \\
        --celltype_col ${params.celltype_col} \\
        --output cistopic_obj.pkl
    """
}
