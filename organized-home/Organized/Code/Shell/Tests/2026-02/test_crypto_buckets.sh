#!/bin/bash

echo "Testing cryptocurrency-related S3 buckets for public access..."
echo "================================================================"

while IFS= read -r bucket_name; do
    echo -n "Testing: $bucket_name.s3.amazonaws.com ... "
    
    response=$(curl -s --max-time 5 "https://$bucket_name.s3.amazonaws.com/" | head -5)
    
    if echo "$response" | grep -q "<ListBucketResult"; then
        echo "✅ OPEN BUCKET FOUND!"
        echo "Bucket: $bucket_name.s3.amazonaws.com"
        file_count=$(echo "$response" | grep -o '<Key>[^<]*</Key>' | wc -l)
        echo "Files visible: $file_count"
        echo "Sample files:"
        echo "$response" | grep -o '<Key>[^<]*</Key>' | head -3 | sed 's/<Key>//g' | sed 's/<\/Key>//g'
        echo "---"
    elif echo "$response" | grep -q "NoSuchBucket"; then
        echo "❌ No such bucket"
    elif echo "$response" | grep -q "AccessDenied"; then
        echo "🔒 Access denied (secured)"
    else
        e️  Other error"
    fi
    
done < crypto_buckets.txt

echo "================================================================"
echo "Scan complete."
