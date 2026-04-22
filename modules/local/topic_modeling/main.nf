process TOPIC_MODELING {
    tag "${meta.id}:n${n_topic}"
    label 'process_long'

    input:
    tuple val(meta), val(n_topic), path(cistopic_obj)

    output:
    tuple val(meta), path("model_${n_topic}.pkl"), emit: model

    script:
    def mallet_mem = (task.memory.toGiga() as int) - 10
    """
    mkdir -p tmp
    pycistopic topic_modeling mallet \\
        -i ${cistopic_obj} \\
        -o model_${n_topic}.pkl \\
        -t ${n_topic} \\
        -p ${task.cpus} \\
        -n ${params.topic_modeling_n_iter} \\
        -a 50 \\
        -A True \\
        -e 0.1 \\
        -E False \\
        -s 555 \\
        -T \$(pwd)/tmp \\
        -m ${mallet_mem} \\
        -b /opt/mallet/bin/mallet
    """
}
