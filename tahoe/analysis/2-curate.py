%cd /PHShome/np492/lustre/harmony/tahoe-100M
from tqdm import tqdm
import pandas as pd
from collections import defaultdict, Counter
import pyarrow as pa
import pyarrow.parquet as pq
import pickle
import numpy as np
import pandas as pd
import h5py
import scanpy as sc
import os

cov = "sample"
max_pf = 3387

# precords = pickle.load(open("plate-records.pickle", "rb"))
cols = ['drug', 'sample', 'BARCODE_SUB_LIB_ID',
        'cell_line_id', 'moa-fine', 'pubchem_cid', 'plate']

df = pd.read_csv("metadata.csv", engine="pyarrow")
df_genes = pd.read_parquet("gene_metadata.parquet")

print(f"{len(df[cov].unique())} batches in dataset")
precords = dict(df.groupby(cov)["features"].sum())
pcells = dict(df.value_counts(cov))
del df




def get_cell_numbers():
    precords = Counter()
    pcells = Counter()
    for i in tqdm(range(max_pf)):        
        _fn = f"parquet/{i+1}.parquet"
        _df = pd.read_parquet(_fn, columns=["genes", cov])
        _df["features"] = list(map(lambda x : x.shape[0] - 1 , _df["genes"]))
        features = _df.groupby(cov)["features"].sum()
        cells = _df.groupby(cov).size()
        precords.update(dict(features))
        pcells.update(dict(cells))
    return precords, pcells


fn_pickle = "pcells-precords.pickle"
if not os.path.exists(fn_pickle):
    precords, pcells = get_cell_numbers(fn_pickle)            
    pickle.dump(dict(pcells = pcells, precords = precords), open(fn_pickle, "wb"))
else:
    dict_pmeta = pickle.load(open(fn_pickle, "rb"))
    precords, pcells = dict_pmeta["precords"], dict_pmeta["pcells"]



        
def write_matrices():
    fds = defaultdict(dict)
    for k in tqdm(precords.keys()):
        _fn = f"h5/{k}.h5"
        fds[k]["fd"] = h5py.File(_fn, "w")
        fds[k]["offset"] = 0
        f = fds[k]["fd"]
        fds[k]["data"] = f.create_dataset("data", (precords[k],), dtype = 'int32')
        fds[k]["indices"] = f.create_dataset("indices", (precords[k],), dtype = 'int32')
        fds[k]["indptr"] = f.create_dataset("indptr", (int(pcells[k]  + 1),), dtype = 'int64')
        fds[k]["indptr"][0] = 0        
    max_pf = 3387
    # for i in tqdm(range(10)):
    for i in tqdm(range(max_pf)):
        _fn = f"parquet/{i+1}.parquet"
        _df = pd.read_parquet(_fn, columns = ["genes", "expressions", cov])
        # samples = _df[cov].unique()
        for p, __df in _df.groupby(cov):
            _ind = np.concatenate(list(map(lambda x : x[1:], __df["genes"].values)))
            _expr = np.concatenate(list(map(lambda x : x[1:], __df["expressions"].values)))
            _indptr = np.cumsum(list(map(lambda x : x.shape[0] - 1 , __df["genes"])))
            N = __df.shape[0]
            assert(_indptr.shape[0] == N)
            _d = fds[p]
            begin = _d["offset"]
            end = begin + N
            _d["indptr"][(begin+1):(end+1)] = _indptr + _d["indptr"][_d["offset"]]
            x1 = _d["indptr"][begin]
            x2 = _d["indptr"][end]
            # print(f"Writing {N} cells from {begin}:{x1} to {end}:{x2} with shape {_expr.shape}")
            _d["data"][x1:x2] = _expr
            _d["indices"][x1:x2] = _ind - 3
            _d["offset"] += N
    for k in precords.keys():    
        fds[k]["fd"].close()

use_cache = False

def cast_to_h5ad():
    for k in (pbar := tqdm(precords.keys())):
        _fn = f"h5/{k}.h5"
        _fn_out = f"h5ad/{k}.h5ad"
        pbar.set_description(f"Processing {k}")
        if os.path.exists(_fn_out) and use_cache:
            continue
        with h5py.File(_fn, "r") as f:
            mat = f
            from scipy.sparse import csr_matrix
            indptr = mat["indptr"][:]
            indices = mat["indices"][:]
            data = mat["data"][:]
            X = csr_matrix((data,indices,indptr), dtype = "int32")
            del data, indices, indptr
            ann = sc.AnnData(X)
            ann.write_h5ad(_fn_out)
            

write_matrices()
cast_to_h5ad()
