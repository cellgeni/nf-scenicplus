include { CREATE_CISTOPIC_OBJECT      } from '../modules/local/create_cistopic_object/main'
include { TOPIC_MODELING              } from '../modules/local/topic_modeling/main'
include { TOPIC_MODELING_EVALUATE     } from '../modules/local/topic_modeling_evaluate/main'
include { PREPARE_GEX_ACC             } from '../modules/local/prepare_gex_acc/main'
include { DOWNLOAD_GENOME_ANNOTATION  } from '../modules/local/download_genome_annotation/main'
include { GET_SEARCH_SPACE            } from '../modules/local/get_search_space/main'
include { MOTIF_ENRICHMENT_CISTARGET  } from '../modules/local/motif_enrichment_cistarget/main'
include { MOTIF_ENRICHMENT_DEM        } from '../modules/local/motif_enrichment_dem/main'
include { PREPARE_MENR                } from '../modules/local/prepare_menr/main'
include { TF_TO_GENE                  } from '../modules/local/tf_to_gene/main'
include { REGION_TO_GENE              } from '../modules/local/region_to_gene/main'
include { EGRN as EGRN_DIRECT         } from '../modules/local/egrn/main'
include { EGRN as EGRN_EXTENDED       } from '../modules/local/egrn/main'
include { AUCCELL as AUCCELL_DIRECT   } from '../modules/local/auccell/main'
include { AUCCELL as AUCCELL_EXTENDED } from '../modules/local/auccell/main'
include { CREATE_SCPLUS_MUDATA        } from '../modules/local/create_scplus_mudata/main'

workflow SCENICPLUS {
    def meta = [id: params.run_id]

    // ── Static resource channels ──────────────────────────────────────────
    ch_rna_h5ad      = Channel.fromPath(params.rna_h5ad,     checkIfExists: true)
    ch_cistarget_db  = Channel.fromPath(params.cistarget_db, checkIfExists: true)
    ch_dem_db        = Channel.fromPath(params.dem_db,        checkIfExists: true)

    // ── Step 1: Build CistopicObject ──────────────────────────────────────
    if (!params.peak_h5ad) {
        error "--peak_h5ad is required"
    }
    ch_peak_h5ad = Channel.fromPath(params.peak_h5ad, checkIfExists: true)
    CREATE_CISTOPIC_OBJECT(
        ch_peak_h5ad.map { h5ad -> [meta, h5ad] },
        ch_rna_h5ad
    )

    ch_cistopic_obj = CREATE_CISTOPIC_OBJECT.out.cistopic_obj

    // ── Step 2: Topic modeling — one job per topic count (parallel) ──────
    ch_per_topic = ch_cistopic_obj
        .combine(Channel.fromList(params.n_topics.tokenize()))
        .map { m, obj, n -> [m, n as Integer, obj] }

    TOPIC_MODELING(ch_per_topic)

    // Collect all per-topic models before evaluation
    ch_all_models = TOPIC_MODELING.out.model.groupTuple()

    // ── Step 3: Evaluate models, binarize topics, compute DARs ───────────
    TOPIC_MODELING_EVALUATE(
        ch_cistopic_obj
            .join(ch_all_models)
    )

    ch_evaluated_obj  = TOPIC_MODELING_EVALUATE.out.cistopic_obj
    ch_region_sets    = TOPIC_MODELING_EVALUATE.out.region_sets

    // ── Step 4: Prepare GEX+ACC MuData and download annotation (parallel) ─
    PREPARE_GEX_ACC(
        ch_evaluated_obj,
        ch_rna_h5ad
    )

    DOWNLOAD_GENOME_ANNOTATION(
        Channel.value(meta)
    )

    ch_mudata         = PREPARE_GEX_ACC.out.mudata
    ch_genome_annot   = DOWNLOAD_GENOME_ANNOTATION.out.genome_annotation
    ch_chromsizes     = DOWNLOAD_GENOME_ANNOTATION.out.chromsizes

    // ── Step 5: Get search space ──────────────────────────────────────────
    GET_SEARCH_SPACE(
        ch_mudata
            .join(ch_genome_annot)
            .join(ch_chromsizes)
    )

    // ── Step 6: Motif enrichment (parallel) ───────────────────────────────
    // motif_annotation path is read from params.motif_annotation inside each module
    MOTIF_ENRICHMENT_CISTARGET(
        ch_region_sets,
        ch_cistarget_db
    )

    MOTIF_ENRICHMENT_DEM(
        ch_region_sets,
        ch_dem_db,
        ch_genome_annot
    )

    // ── Step 7: Prepare motif enrichment results ──────────────────────────
    PREPARE_MENR(
        MOTIF_ENRICHMENT_CISTARGET.out.results
            .join(MOTIF_ENRICHMENT_DEM.out.results),
        ch_mudata
    )

    ch_cistromes_direct   = PREPARE_MENR.out.cistromes_direct
    ch_cistromes_extended = PREPARE_MENR.out.cistromes_extended
    ch_tf_names           = PREPARE_MENR.out.tf_names

    // ── Step 8: TF-to-gene and region-to-gene (parallel) ─────────────────
    TF_TO_GENE(
        ch_mudata.join(ch_tf_names)
    )

    REGION_TO_GENE(
        ch_mudata.join(GET_SEARCH_SPACE.out.search_space)
    )

    ch_tf2g  = TF_TO_GENE.out.adjacencies
    ch_r2g   = REGION_TO_GENE.out.adjacencies

    // ── Step 9: eGRN inference – direct and extended (parallel) ──────────
    EGRN_DIRECT(
        ch_tf2g
            .join(ch_r2g)
            .join(ch_cistromes_direct),
        ch_cistarget_db,
        false   // is_extended
    )

    EGRN_EXTENDED(
        ch_tf2g
            .join(ch_r2g)
            .join(ch_cistromes_extended),
        ch_cistarget_db,
        true    // is_extended
    )

    // ── Step 10: AUCell scoring (parallel) ────────────────────────────────
    AUCCELL_DIRECT(
        ch_mudata.join(EGRN_DIRECT.out.egrn),
        'direct'
    )

    AUCCELL_EXTENDED(
        ch_mudata.join(EGRN_EXTENDED.out.egrn),
        'extended'
    )

    // ── Step 11: Create final SCENIC+ MuData ─────────────────────────────
    CREATE_SCPLUS_MUDATA(
        ch_mudata
            .join(AUCCELL_DIRECT.out.auc_mudata)
            .join(AUCCELL_EXTENDED.out.auc_mudata)
            .join(EGRN_DIRECT.out.egrn)
            .join(EGRN_EXTENDED.out.egrn)
    )
}
