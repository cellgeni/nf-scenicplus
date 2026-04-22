process TOPIC_MODELING_EVALUATE {
    tag "${meta.id}"
    label 'process_medium'

    publishDir "${params.outdir}/topic_modeling", mode: 'copy', pattern: "cistopic_obj_evaluated.pkl"
    publishDir "${params.outdir}/region_sets",    mode: 'copy', pattern: "region_sets"

    input:
    tuple val(meta), path(cistopic_obj), path(models)

    output:
    tuple val(meta), path("cistopic_obj_evaluated.pkl"), emit: cistopic_obj
    tuple val(meta), path("region_sets"),                emit: region_sets

    script:
    """
    topic_modeling_evaluate.py \\
        --cistopic_obj ${cistopic_obj} \\
        --models ${models.join(' ')} \\
        --n_topics_select ${params.n_topics_select} \\
        --celltype_col ${params.celltype_col} \\
        --output_cistopic_obj cistopic_obj_evaluated.pkl \\
        --output_region_sets_dir region_sets \\
        --n_cpu ${task.cpus}
    """
}
