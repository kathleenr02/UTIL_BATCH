#!/bin/bash -l
# Kathleen Ramage, University of Glasgow
# 21/05/2026

source /etc/profile.d/modules.sh

echo "Starting BCM scaler replay script"

RUNNUMBER=$1
MAXEVENTS=${2:--1}

if [[ -z "$RUNNUMBER" ]]; then
    echo "I need a Run Number!"
    echo "Usage: sbatch replay_bcm_scalers.sh RUNNUMBER [MAXEVENTS]"
    exit 2
fi

if [[ "${USER}" = "cdaq" ]]; then
    echo "Warning: running as cdaq. Exiting."
    exit 2
fi

if [[ "${HOSTNAME}" = *"farm"* ]]; then
    REPLAYPATH="/group/c-pionlt/USERS/${USER}/hallc_replay_lt"

    module purge
    module use /cvmfs/oasis.opensciencegrid.org/jlab/scicomp/sw/el9/modulefiles
    module load root/6.24.08-gcc11.4.0

    source "/u/group/c-pionlt/USERS/${USER}/replay_lt_env/bin/activate"

    cd "$REPLAYPATH" || exit 1
    source "$REPLAYPATH/setup.sh"
else
    echo "Unknown host: ${HOSTNAME}"
    exit 2
fi

UTILPATH="${REPLAYPATH}/UTIL_PION"

RAWFILE="/cache/hallc/c-pionlt/raw/shms_all_${RUNNUMBER}.dat"
MSSFILE="/mss/hallc/c-pionlt/raw/shms_all_${RUNNUMBER}.dat"

x=1
while [[ ! -s "$RAWFILE" ]]; do
    echo "Cached file missing or empty:"
    ls -lh "$RAWFILE" 2>/dev/null
    echo "Requesting from MSS:"
    echo "  $MSSFILE"

    jcache get "$MSSFILE"

    if [[ $x -gt 100 ]]; then
        echo "Failed to stage $RAWFILE after repeated attempts"
        exit 3
    fi

    x=$((x + 1))
    sleep 60
done

echo "Found cached raw file:"
ls -lh "$RAWFILE"

mkdir -p "$REPLAYPATH/ROOTfiles/Scalers"
mkdir -p "$REPLAYPATH/REPORT_OUTPUT/Scalers"

cd "$REPLAYPATH" || exit 1

echo "Running scaler replay for run ${RUNNUMBER}"

$REPLAYPATH/hcana -l -q "SCRIPTS/COIN/SCALERS/replay_coin_scalers.C(${RUNNUMBER},${MAXEVENTS})"

echo "Done."
echo "Output should be:"
echo "/volatile/hallc/c-pionlt/${USER}/ROOTfiles/Scalers/coin_replay_scalers_${RUNNUMBER}_${MAXEVENTS}.root"

exit 0
