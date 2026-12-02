ENERGYSCRIPT=$(dirname -- "$BASH_SOURCE")/gpu_nvidia.sh
ENERGYTYPE="NOMOD"
# Note: the watt values need any to reach peak and reset
# Noticed that to reset is fast, no time needed between loops
# They are a rate of power being used
declare -i SLEEP_TO_FINISH=3
declare -i SLEEP_TO_RESET=0
