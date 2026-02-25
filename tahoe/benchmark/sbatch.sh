#!/bin/bash
#! This line is a comment
#! Make sure you only have comments and #SBATCH directives between here and the end of the #SBATCH directives, or things will break
#! Name of the job:
#SBATCH -J arr
#SBATCH --exclusive
#! Output filename:
#! %A means slurm job ID and %a means array index
#SBATCH --output=job_logs/array_%A_%a.out
#! Errors filename:
#SBATCH --error=job_logs/array_%A_%a.err
#! Number of nodes to be allocated for the job (for single core jobs always leave this at 1)
#SBATCH --nodes=1
#! Number of tasks. By default SLURM assumes 1 task per node and 1 CPU per task. (for single core jobs always leave this at 1)
#SBATCH --ntasks=1
#! How many many cores will be allocated per task? (for single core jobs always leave this at 1)
#SBATCH --cpus-per-task=2
#! Estimated runtime: hh:mm:ss (job is force-stopped after if exceeded):
#SBATCH --time=00:10:00
#! Estimated maximum memory needed (job is force-stopped if exceeded):
#! RAM is allocated in 3420mb blocks, you are charged per block used,
#! and unused fractions of blocks will not be usable by others.
#SBATCH --mem=200gb
#! This is the partition name.
#SBATCH -p normal


#! mail alert at start, end and abortion of execution
#! emails will default to going to your email address
#! you can specify a different email address manually if needed.
#SBATCH --mail-type=ALL
#SBATCH --mail-user=nik.patik@gmail.com
# eval "$(/PHShome/np492/miniconda3/bin/conda shell.bash hook)"
# conda activate Renv
export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK
echo "Sourcing $1"
. $1
mkdir -p job_logs/
echo "Working directory $PWD"
SCRIPT=$2
LINE_NO=$SLURM_ARRAY_TASK_ID
CMD=$(sed -n "${LINE_NO},1p" $SCRIPT)
echo "Executing $CMD"
$CMD
