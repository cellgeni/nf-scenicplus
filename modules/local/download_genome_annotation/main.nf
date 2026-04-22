process DOWNLOAD_GENOME_ANNOTATION {
    tag "${meta.id}"
    label 'process_low'

    publishDir "${params.outdir}/genome", mode: 'copy'

    input:
    val meta

    output:
    tuple val(meta), path("genome_annotation.tsv"), emit: genome_annotation
    tuple val(meta), path("chromsizes.tsv"),         emit: chromsizes

    script:
    def no_ucsc_flag = params.use_ucsc_chromosome_style ? "" : "--do_not_use_ucsc_chromosome_style"
    """
    scenicplus prepare_data download_genome_annotations \\
        --species ${params.species_biomart} \\
        --genome_annotation_out_fname genome_annotation.tsv \\
        --chromsizes_out_fname chromsizes.tsv \\
        --biomart_host ${params.biomart_host} \\
        ${no_ucsc_flag}

    if [ ! -s chromsizes.tsv ]; then
        # NCBI lookup failed: chromsizes were not written and genome_annotation.tsv
        # still has Ensembl-style chromosome names (e.g. "1", "MT").
        wget -q -O chromsizes_raw.tsv \\
            "http://hgdownload.cse.ucsc.edu/goldenPath/${params.ucsc_genome}/bigZips/${params.ucsc_genome}.chrom.sizes"
        printf 'Chromosome\tStart\tEnd\n' > chromsizes.tsv
        awk '{print \$1"\t0\t"\$2}' chromsizes_raw.tsv >> chromsizes.tsv

        if ${params.use_ucsc_chromosome_style}; then
            # Rename chromosomes in genome_annotation.tsv to UCSC style:
            #   MT  -> chrM   (mitochondrial special case)
            #   1   -> chr1   (all other assembled chromosomes)
            awk 'BEGIN{OFS="\\t"} NR==1{print} NR>1{chr=\$1; if(chr=="MT") chr="chrM"; else if(chr!~/^chr/) chr="chr"chr; \$1=chr; print}' \\
                genome_annotation.tsv > _tmp_annot.tsv
            mv _tmp_annot.tsv genome_annotation.tsv
        fi
    fi
    """
}
