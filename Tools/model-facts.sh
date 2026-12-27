#!/bin/sh
# Compares the model files in a folder with the ones on Liquid AI's pages, and prints the facts for
# DownloadableModel in ModelFile.swift. Reads only: it uploads and changes nothing.
#
#   sh Tools/model-facts.sh Benchside/Resources/Models
set -eu
folder=${1:?"Usage: sh Tools/model-facts.sh <folder with the .gguf files>"}

facts() {
    page=$1 file=$2
    echo "$file"
    json=$(curl -fsSL "https://huggingface.co/api/models/$page/revision/main?blobs=true") || { echo "  Could not read $page"; return; }
    theirs=$(printf '%s' "$json" | python3 -c '
import json, sys
page = json.load(sys.stdin)
for f in page["siblings"]:
    if f["rfilename"] == sys.argv[1]:
        print(page["sha"], f["lfs"]["size"], f["lfs"]["sha256"])' "$file")
    if [ -z "$theirs" ]; then echo "  Not on $page"; return; fi
    set -- $theirs
    echo "  proof: .init(revision: \"$1\", bytes: $2, sha256: \"$3\")"
    if [ ! -f "$folder/$file" ]; then echo "  Not in $folder, so not compared"; return; fi
    ours=$(shasum -a 256 "$folder/$file" | cut -d ' ' -f 1)
    if [ "$ours" = "$3" ]; then echo "  Same file as ours"; else echo "  NOT the same as ours: $ours"; fi
}

facts LiquidAI/LFM2.5-1.2B-Instruct-GGUF LFM2.5-1.2B-Instruct-QAD-Q4_0.gguf
facts LiquidAI/LFM3-1.7B-GGUF LFM3-1.7B-QAD-Q4_0.gguf
