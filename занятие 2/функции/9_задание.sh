log() { printf '%s %s\n' "$(date -Iseconds)" "$*" >> "${LOG_FILE:-events.log}"; }
log "${@:-Application started}"
