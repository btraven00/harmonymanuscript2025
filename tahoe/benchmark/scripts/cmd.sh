# ./RunHarmony.R -d tahoe -k 50 -p 20 -i 5 -o outs/ -f sample -r 1

# batches=(50 100 200 400 800)
batches=(1 2 4 8 16)
for i in ${batches[@]};do
    for r in $(seq 4); do
	echo ./RunHarmony.R -c old -d tahoe-profile -p 20 -i 10 -o outs/ -f sample -r $r -m $(( $i*50 ))B -n 16												
	echo ./RunHarmony.R -c old -d tahoe-profile -p 20 -i 10 -o outs/ -f sample -r $r -m ${i}M -n 16
    done
done
