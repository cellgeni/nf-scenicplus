process GET_SEARCH_SPACE {
    tag "${meta.id}"
    label 'process_low'

    publishDir "${params.outdir}/search_space", mode: 'copy'

    input:
    tuple val(meta), path(mudata), path(genome_annotation), path(chromsizes)

    output:
    tuple val(meta), path("search_space.tsv"), emit: search_space

    script:
    def gene_boundaries_flag = params.use_gene_boundaries ? "--use_gene_boundaries" : ""
    def remove_promoters_flag = params.remove_promoters   ? "--remove_promoters"    : ""
    """
    scenicplus prepare_data search_spance \\
        --multiome_mudata_fname ${mudata} \\
        --gene_annotation_fname ${genome_annotation} \\
        --chromsizes_fname ${chromsizes} \\
        --out_fname search_space.tsv \\
        ${gene_boundaries_flag} \\
        --upstream ${params.upstream} \\
        --downstream ${params.downstream} \\
        --extend_tss ${params.extend_tss} \\
        ${remove_promoters_flag}
    """
}
