### Installing the conda environment

To install the environment use the conda-environment.txt

The `_incremental_pca.py` needs to be patched at the environment
generated. It contains the truncated pca which accelerates the
streaming PCA procedure but it is not yet upstream in the scikit-learn
and needs to be patched manually.

To do that just overwrite the `_incremental_pca.py` to the
`envs/cellxgene2024/lib/python3.11/site-packages/sklearn/decomposition`
location.

