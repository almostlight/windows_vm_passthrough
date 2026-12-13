#!/bin/bash

## Load VM variables (VM_MEMORY in MB), written by setup.sh into the hook dir
HOOK_DIR=$(cd "$(dirname "$(realpath "$0")")/../.." && pwd)
VM_VARS="$HOOK_DIR/vm-vars.conf"
if [[ -r "$VM_VARS" ]]; then
    source "$VM_VARS"
fi
VM_MEMORY=${VM_MEMORY:-16384}

HUGEPAGES_PATH="/sys/kernel/mm/hugepages/hugepages-2048kB/nr_hugepages"
if [[ ! -w "$HUGEPAGES_PATH" ]]; then
    echo "2048 kB hugepages are not available on this kernel: $HUGEPAGES_PATH" >&2
    exit 1
fi

## Calculate number of hugepages to allocate from memory (in MB)
PAGE_SIZE_KB=$(awk '/Hugepagesize/ { print $2 }' /proc/meminfo)
HUGEPAGES=$(( VM_MEMORY * 1024 / PAGE_SIZE_KB ))

echo "Allocating $HUGEPAGES hugepages at 2048 KiB per page..."
echo "$HUGEPAGES" > "$HUGEPAGES_PATH"
ALLOC_PAGES=$(cat "$HUGEPAGES_PATH")

## If successful, notify user
if [ "$ALLOC_PAGES" -eq "$HUGEPAGES" ]; then
    echo "Successfully allocated $ALLOC_PAGES / $HUGEPAGES pages!"
fi

## Drop caches to free up memory for hugepages if not successful
if [ "$ALLOC_PAGES" -ne "$HUGEPAGES" ]; then
    echo 3 > /proc/sys/vm/drop_caches
fi

## If not successful, try up to MAX_TRIES times to allocate
MAX_TRIES=1000
TRIES=0
while (( ALLOC_PAGES != HUGEPAGES && TRIES < MAX_TRIES )); do
    ## Defrag RAM then try to allocate pages again
    echo 1 > /proc/sys/vm/compact_memory
    echo "$HUGEPAGES" > "$HUGEPAGES_PATH"
    ALLOC_PAGES=$(cat "$HUGEPAGES_PATH")
    let TRIES+=1
done

if [ "$ALLOC_PAGES" -eq "$HUGEPAGES" ]; then
    echo "Successfully allocated $ALLOC_PAGES / $HUGEPAGES pages!"
fi

## If still unable to allocate all requested pages, revert hugepages and quit
if [ "$ALLOC_PAGES" -ne "$HUGEPAGES" ]; then
    echo "Not able to allocate all hugepages ($ALLOC_PAGES / $HUGEPAGES). Reverting..." >&2
    echo 0 > "$HUGEPAGES_PATH"
    exit 1
fi

sleep 1
