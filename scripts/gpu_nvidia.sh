#!/bin/bash

# --------- Run HWMON --------- #

function powerLog() {
    LOCALPATH=$1
    LOCALDATE=$2
    echo "nvidia-smi" > $LOCALPATH/nvidiasmi-${LOCALDATE}.out

    nvidia-smi --query-gpu=power.draw --format=noheader --loop-ms=1000 >> $LOCALPATH/nvidiasmi-${LOCALDATE}.out

}

powerLog "$1" "$2"
