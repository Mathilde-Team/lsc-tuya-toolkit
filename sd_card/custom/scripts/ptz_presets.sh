#!/bin/sh

# La position (ecrite a chaque mouvement) reste en RAM ; seuls les prereglages,
# rarement modifies, sont copies sur la SD (SD_STATE) puis synchronises.
STATE_DIR="/tmp/ptzstate"
SD_STATE="/tmp/sd/custom/state"
PRESETS_DB="${STATE_DIR}/ptz_presets.db"
POS_FILE="${STATE_DIR}/ptz_position"

mkdir -p "${STATE_DIR}" >/dev/null 2>&1 || true
[ -f "${PRESETS_DB}" ] || cp "${SD_STATE}/ptz_presets.db" "${PRESETS_DB}" 2>/dev/null || : > "${PRESETS_DB}"

persist() {
    mkdir -p "${SD_STATE}" 2>/dev/null
    cp "${PRESETS_DB}" "${SD_STATE}/ptz_presets.db" 2>/dev/null && sync
}
[ -f "${POS_FILE}" ] || echo "180,98,0" > "${POS_FILE}"

ACTION=""
NAME=""
ID=""

while [ $# -gt 0 ]; do
    case "$1" in
        -a) ACTION="$2"; shift 2 ;;
        -m) NAME="$2"; shift 2 ;;
        -n) ID="$2"; shift 2 ;;
        *) shift 1 ;;
    esac
done

next_id() {
    if [ ! -s "${PRESETS_DB}" ]; then
        echo "1"
        return
    fi
    awk -F, 'BEGIN{m=0} {if ($1+0>m) m=$1+0} END{print m+1}' "${PRESETS_DB}"
}

case "$ACTION" in
    add_preset)
        [ -z "${NAME}" ] && NAME="Preset"
        CUR="$(cat "${POS_FILE}" 2>/dev/null || echo "180,98,0")"
        X="$(echo "${CUR}" | awk -F, '{print $1}')"
        Y="$(echo "${CUR}" | awk -F, '{print $2}')"
        Z="$(echo "${CUR}" | awk -F, '{print $3}')"
        NID="$(next_id)"
        echo "${NID},${NAME},${X},${Y},${Z}" >> "${PRESETS_DB}"
        persist
        echo "${NID}"
        ;;
    del_preset)
        if [ -n "${ID}" ]; then
            grep -Ev "^${ID}," "${PRESETS_DB}" > "${PRESETS_DB}.tmp" 2>/dev/null || true
            mv "${PRESETS_DB}.tmp" "${PRESETS_DB}"
            persist
        fi
        echo "OK"
        ;;
    set_home_position)
        cp "${POS_FILE}" "${STATE_DIR}/ptz_home" 2>/dev/null || true
        mkdir -p "${SD_STATE}" 2>/dev/null
        cp "${POS_FILE}" "${SD_STATE}/ptz_home" 2>/dev/null && sync
        echo "OK"
        ;;
    get_presets)
        # format attendu par onvif_simple_server : numero=nom,pan,tilt,zoom
        awk -F, 'NF>=5 {print $1 "=" $2 "," $3 "," $4 "," $5}' "${PRESETS_DB}"
        ;;
    *)
        echo ""
        ;;
esac
