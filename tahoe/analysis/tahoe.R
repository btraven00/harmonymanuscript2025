library(hdf5r)
embed.filepath = "/PHShome/np492/lustre/harmony/tahoe-100M/outs/pca.h5"
f = H5File$new(embed.filepath, "r")
message(paste("Reading PCAs from",embed.filepath))
dim_red  = f[["pca"]]$read()
message(paste("Transposing", dim(dim_red)))
## dim_red = t(dim_red)
## gc()
message(paste("PCA dimensions:",nrow(dim_red), ncol(dim_red)))
## dim_red = dim_red/sqrt(nrow(dim_red))

meta.filepath = "/PHShome/np492/lustre/harmony/tahoe-100M/outs/meta-aligned.csv"
message(paste("Reading metadata from",meta.filepath))
meta_df = as.data.frame(data.table::fread(meta.filepath))
meta_df$idx_orig = seq(ncol(dim_red))

## library(dplyr)
## meta_df = meta_df %>% group_by(batch) %>% slice_sample(n=3000)
## dim_red = dim_red[meta_df$idx,]


## stopifnot(nrow(meta_df) == nrow(dim_red))
