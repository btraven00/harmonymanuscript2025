meta.filepath = paste0("/PHShome/np492/lustre/harmony/tahoe-100M/outs/experiment/meta-", args$magic, ".csv")
message(paste("Reading metadata from",meta.filepath))
meta_df = as.data.frame(data.table::fread(meta.filepath))


library(hdf5r)
embed.filepath = paste0("/PHShome/np492/lustre/harmony/tahoe-100M/outs/experiment/pca-",args$magic,".h5")
f = H5File$new(embed.filepath, "r")
message(paste("Reading PCAs from",embed.filepath))
## dim_red <- dim_red.full[,]
dim_red  = f[["pca"]][1:as.integer(args$number_of_pcs),]
message(paste("Transposing", dim(dim_red)))
## dim_red = t(dim_red)
meta_df$idx_orig = seq(ncol(dim_red))


## stopifnot(nrow(meta_df) == nrow(dim_red))
