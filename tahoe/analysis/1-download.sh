
for i in $(seq 1 3387);do
    url="https://huggingface.co/api/datasets/tahoebio/Tahoe-100M/parquet/expression_data/train/$i.parquet"
    file="/PHShome/np492/lustre/harmony/tahoe-100M/$i.parquet"
    echo $file
    if [ ! -f "$file" ]; then	
       echo "Downloading $url"
       curl -L -o $file $url
   fi      
done
