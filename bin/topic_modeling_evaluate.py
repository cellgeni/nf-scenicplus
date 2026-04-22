#!/usr/bin/env python3
"""
Select the best topic model, binarize topics, compute DARs, and write BED files
for each topic/DAR set in the region_sets folder structure expected by pycistarget.

Output region_sets structure:
    region_sets/
    ├── topics_otsu/
    │   ├── Topic_1.bed
    │   └── ...
    ├── topics_top3k/
    │   └── ...
    └── DARs/
        └── {celltype}.bed
"""
import argparse
import os
import pickle
import re
import sys

import pandas as pd
from pycisTopic.diff_features import find_diff_features, impute_accessibility
from pycisTopic.lda_models import evaluate_models
from pycisTopic.topic_binarization import binarize_topics


def parse_args():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cistopic_obj",         required=True)
    parser.add_argument("--models",               required=True, nargs='+')
    parser.add_argument("--n_topics_select",      type=int, required=True)
    parser.add_argument("--celltype_col",         default="cell_type")
    parser.add_argument("--output_cistopic_obj",  required=True)
    parser.add_argument("--output_region_sets_dir", required=True)
    parser.add_argument("--n_cpu",                type=int, default=1)
    return parser.parse_args()


def region_name_to_bed_row(region_name: str):
    """Convert 'chr1:1000-2000' → ['chr1', '1000', '2000']."""
    m = re.match(r"^(.+):(\d+)-(\d+)$", region_name)
    if m:
        return [m.group(1), m.group(2), m.group(3), region_name]
    # Fall back: return as-is in name field
    return [region_name, "0", "1", region_name]


def write_bed(regions_index, bed_path: str):
    os.makedirs(os.path.dirname(bed_path), exist_ok=True)
    rows = [region_name_to_bed_row(r) for r in regions_index]
    pd.DataFrame(rows).to_csv(bed_path, sep="\t", header=False, index=False)


def main():
    args = parse_args()

    with open(args.cistopic_obj, "rb") as fh:
        cistopic_obj = pickle.load(fh)

    models = []
    for model_file in args.models:
        with open(model_file, "rb") as fh:
            models.extend(pickle.load(fh))

    # ── Select the best model ───────────────────────────────────────────────
    selected_model = evaluate_models(
        models,
        # select_model=args.n_topics_select,
        min_topics_coh = 2,
        return_model=True,
        plot=False,
    )
    cistopic_obj.add_LDA_model(selected_model)

    # ── Binarize topics (regions) ───────────────────────────────────────────
    region_bin_topics_otsu = binarize_topics(
        cistopic_obj,
        target="region",
        method="otsu",
        plot=False,
    )
    region_bin_topics_top3k = binarize_topics(
        cistopic_obj,
        target="region",
        method="ntop",
        ntop=3000,
        plot=False,
    )

    # ── Compute DARs via imputed accessibility ─────────────────────────────
    markers_dict = {}
    if args.celltype_col in cistopic_obj.cell_data.columns:
        try:
            imputed_acc = impute_accessibility(cistopic_obj, scale_factor=10**6)
            markers_dict = find_diff_features(
                cistopic_obj,
                imputed_acc,
                variable=args.celltype_col,
                n_cpu=args.n_cpu,
            )
        except Exception as exc:
            print(f"WARNING: DAR computation failed ({exc}). Skipping DARs.", file=sys.stderr)
    else:
        print(
            f"WARNING: '{args.celltype_col}' not in cell_data columns. Skipping DARs.",
            file=sys.stderr,
        )

    # ── Write BED files ─────────────────────────────────────────────────────
    out_dir = args.output_region_sets_dir

    for topic, df in region_bin_topics_otsu.items():
        write_bed(
            df.index,
            os.path.join(out_dir, "topics_otsu", f"{topic}.bed"),
        )

    for topic, df in region_bin_topics_top3k.items():
        write_bed(
            df.index,
            os.path.join(out_dir, "topics_top3k", f"{topic}.bed"),
        )

    for celltype, df in markers_dict.items():
        sig = df[df["Adjusted_pval"] < 0.05] if "Adjusted_pval" in df.columns else df
        if len(sig) == 0:
            continue
        safe_name = re.sub(r"[^\w.-]", "_", str(celltype))
        write_bed(
            sig.index,
            os.path.join(out_dir, "DARs", f"{safe_name}.bed"),
        )

    print(
        f"Region sets written to {out_dir}: "
        f"{len(region_bin_topics_otsu)} otsu topics, "
        f"{len(region_bin_topics_top3k)} top3k topics, "
        f"{len(markers_dict)} DAR sets"
    )

    # ── Save updated CistopicObject ─────────────────────────────────────────
    with open(args.output_cistopic_obj, "wb") as fh:
        pickle.dump(cistopic_obj, fh)

    print(f"Updated CistopicObject saved to {args.output_cistopic_obj}")


if __name__ == "__main__":
    main()
