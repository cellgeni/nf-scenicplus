#!/usr/bin/env python3
import argparse
import pickle
import sys

import scanpy as sc
import scipy.sparse as sparse
from pycisTopic.cistopic_class import create_cistopic_object


def parse_args():
    parser = argparse.ArgumentParser()
    parser.add_argument("--peak_h5ad",     required=True, help="ATAC peak matrix h5ad")
    parser.add_argument("--rna_h5ad",      required=True)
    parser.add_argument("--sample_id_col", default="sample_id")
    parser.add_argument("--celltype_col",  default="cell_type")
    parser.add_argument("--blacklist",     default=None)
    parser.add_argument("--output",        required=True)
    return parser.parse_args()


def add_rna_metadata(cistopic_obj, rna_h5ad, sample_id_col, celltype_col):
    rna = sc.read_h5ad(rna_h5ad)
    cols = [c for c in [sample_id_col, celltype_col] if c in rna.obs.columns]
    if not cols:
        print(
            f"WARNING: neither '{sample_id_col}' nor '{celltype_col}' found in RNA obs. "
            "Skipping metadata transfer.",
            file=sys.stderr,
        )
        return
    meta = rna.obs[cols].copy()
    meta.index = meta.index.astype(str)
    common = [c for c in cistopic_obj.cell_names if c in meta.index]
    if len(common) == 0:
        print(
            "WARNING: no common barcodes between ATAC and RNA. "
            "Metadata not transferred.",
            file=sys.stderr,
        )
        return
    cistopic_obj.add_cell_data(meta.loc[common])


def main():
    args = parse_args()

    adata = sc.read_h5ad(args.peak_h5ad)
    mat = adata.X
    if not sparse.issparse(mat):
        mat = sparse.csr_matrix(mat)
    frag_mat = mat.T.tocsr()

    cistopic_obj = create_cistopic_object(
        fragment_matrix=frag_mat,
        cell_names=list(adata.obs_names),
        region_names=list(adata.var_names),
        path_to_blacklist=args.blacklist,
        path_to_fragments={},
    )

    add_rna_metadata(cistopic_obj, args.rna_h5ad, args.sample_id_col, args.celltype_col)

    with open(args.output, "wb") as fh:
        pickle.dump(cistopic_obj, fh)

    print(f"CistopicObject saved to {args.output}")
    print(f"  Cells:   {len(cistopic_obj.cell_names)}")
    print(f"  Regions: {len(cistopic_obj.region_names)}")


if __name__ == "__main__":
    main()
