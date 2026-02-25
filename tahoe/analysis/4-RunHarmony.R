#!/usr/bin/env Rscript
sessionInfo()
library(argparse)
library(peakRAM)
library(cli)
library(jsonlite)
library(harmony)


load.script.location <- "./harmony-scripts/"

## # create parser object
parser <- ArgumentParser()

parser$add_argument("-d", "--dataset", action="store", default=NULL, required = TRUE,
                    help=paste("Dataset loading script name located in", load.script.location))

parser$add_argument("-r", "--replicate", action="store", default=1, required = TRUE,
                    help="Replicate")

parser$add_argument("-p", "--number_of_pcs", action="store", default=NULL, required=FALSE,
                    help = "Number of dominant PCs to be used for the correction")

parser$add_argument("-o", "--output_dir", action="store", default="./", required = TRUE,
                    help="Store runtime results in directory")

parser$add_argument("-n", "--ncpus", action="store", default=1, required = FALSE,
                    help="Number of CPUS to be used")

parser$add_argument("-k", "--harmony_clusters", action="store", default=100, required = FALSE,
                    help="Number of harmony clusters")

parser$add_argument("-i", "--iterations", action="store", default=10, required = FALSE,
                    help="Harmony Iterations")

parser$add_argument("-t", "--theta", action="store", default=NULL, required = FALSE,
                    help="Harmony theta")

parser$add_argument("-s", "--sigma", action="store", default=0.1, required = FALSE,
                    help="Harmony sigma")

parser$add_argument("-c", "--harmony_version", action="store", default="harmony", required = FALSE,
                    help="Harmony version to use")

parser$add_argument("-f", "--covariate_factors", action="store", default="batch", required = FALSE,
                    help="Specify the covariate to be corrected in the dataset, if multiple these need to be comma separated")

parser$add_argument("-m", "--magic", action="store", default=NULL, required = FALSE,
                    help="Magic index")


## # get command line options, if help option encountered print help and exit,
## # otherwise if options not found on command line then set defaults, 
args <- parser$parse_args()

set.seed(args$rep)

## LOAD dataset, assumes that script creates a dim_red and meta_df variable
SCRIPT <- paste0(load.script.location, args$dataset, ".R")



source(SCRIPT)
stopifnot(nrow(meta_df) == ncol(dim_red))

if(!is.null(args$number_of_pcs) && (as.integer(args$number_of_pcs) != nrow(dim_red))){
    dim_red <- dim_red[1:as.integer(args$number_of_pcs),]
    gc()
} else {
    args$number_of_pcs <- nrow(dim_red)
}

print(args)
covariate <-  unlist(strsplit(args$covariate_factors, ","))
total_batches = sapply(covariate, function(x) {length(unique(meta_df[[x]]))})

total_cells <- ncol(dim_red)

print(paste("Total cells of", args$dataset, ":", total_cells))
print(paste("Total batches of", args$dataset, " for covariate", names(total_batches), total_batches))

args$batches_included <- total_batches
args$covariates <- length(covariate)
args$cells_included <- total_cells

message(toJSON(args, auto_unbox = TRUE, pretty = TRUE))

data <- args
exported.args <- toJSON(data)
hash_string <- hash_md5(exported.args)


if(is.null(args$theta)){
  theta = NULL
} else {
    ## theta =  rep(as.numeric(args$theta), length(covariate))
    theta =  as.numeric(unlist(strsplit(args$theta, ",")))
}



ncores <- as.integer(args$ncpus)
## Harmony params
K <- as.integer(args$harmony_clusters)
sigma <- as.numeric(args$sigma)
message(paste("Sigma:",sigma))
max_iter <- as.integer(args$iterations)

print(dim(dim_red))


## gc()

exported.args <- toJSON(args)
hash_args = hash_md5(exported.args)

message(paste("Args id", hash_args))




get.memory <- function(type){    
    pid = Sys.getpid()
    res = system(paste0("grep VmPeak /proc/",pid,"/status"), intern = TRUE)
    print(paste0("Peak memory ", res))
    peak.ram.kb = as.integer(gsub("[^0-9]","", res))
    if (type == "baseline") {
        current.ram.kb = as.integer(as.integer(system(paste0("grep -oE '^[[:space:]]*[0-9]+' /proc/",pid,"/statm"), intern = TRUE))*4)
        return(min(current.ram.kb, peak.ram.kb))
    }
    return(peak.ram.kb)
}

baseline = get.memory("baseline")
old.peak = get.memory("peak")
## Run harmony!
mem <- peakRAM({
    if (args$harmony_version == "harmony") {
        harmonyObj <- RunHarmony(dim_red,
                             meta_df,
                             covariate,
                             nclust = K,
                             plot_convergence = T,
                             theta = theta,
                             sigma = sigma,
                             ncores = ncores,
                             return_object = TRUE)
    } else {
        harmonyObj = HarmonyMatrix(dim_red, meta_df, covariate, do_pca=FALSE)
    }       
})

new.peak = get.memory("peak")
if (old.peak == new.peak) {
    warning("Incorrect measurement")
}
total.memory = new.peak - baseline

ggplot2::ggsave(paste0(args$output_dir,"/convergence-", hash_args, ".png"), create.dir=TRUE)
if (args$harmony_version == "harmony") {
    harmony_embeddings <- t(harmonyObj$getZcorr())
} else {
    harmony_embeddings = harmonyObj
}
## Rs <- t(harmonyObj$getR())
harmonyObj = NULL
gc()


data$peak_memory <- total.memory / 1024 ##MB
data$elapsed_secs <- mem$Elapsed_Time_sec
print(toJSON(data, auto_unbox = TRUE, pretty = TRUE))

fn <- paste0(args$output_dir,"/embeddings-", hash_args, ".h5")
message(paste0("Exporting embeddings to ", fn))
library(hdf5r)
f = H5File$new(fn, "w")
f$create_dataset("harmony", harmony_embeddings)
## f$create_dataset("R", Rs)
f$close_all()


message(paste("Matrix dimensions", dim(harmony_embeddings)))

fn <- paste0(args$output_dir,"/", hash_args, ".txt")
message(paste("Writing to", fn))
fileConn<-file(fn)
writeLines(toJSON(data, auto_unbox = TRUE, pretty = TRUE), fileConn)
close(fileConn)
print(toJSON(data, auto_unbox = TRUE, pretty = TRUE))
