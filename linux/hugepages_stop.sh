#!/bin/bash

HUGEPAGES_PATH="/sys/kernel/mm/hugepages/hugepages-2048kB/nr_hugepages"

## Remove Hugepages
echo "Releasing hugepage memory back to the host..."
echo 0 > "$HUGEPAGES_PATH"

## Advise if successful
ALLOC_PAGES=$(cat "$HUGEPAGES_PATH")

if [ "$ALLOC_PAGES" -eq 0 ]; then
    echo "Memory successfully released!"
else
    echo "Could not release all hugepages ($ALLOC_PAGES still allocated)." >&2
fi

sleep 1
