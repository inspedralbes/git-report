#!/usr/bin/env bash
# =============================================================================
# lib/utils.sh — Funcions utilitàries generals
# =============================================================================

# Colors per a la sortida de terminal (desactivats si no és un TTY)
if [[ -t 2 ]]; then
    _CLR_RED='\033[0;31m'
    _CLR_YELLOW='\033[0;33m'
    _CLR_GREEN='\033[0;32m'
    _CLR_CYAN='\033[0;36m'
    _CLR_RESET='\033[0m'
else
    _CLR_RED=''
    _CLR_YELLOW=''
    _CLR_GREEN=''
    _CLR_CYAN=''
    _CLR_RESET=''
fi

# -----------------------------------------------------------------------------
# Logging
# -----------------------------------------------------------------------------

log_info() {
    echo -e "${_CLR_CYAN}[INFO]${_CLR_RESET}  $*" >&2
}

log_warning() {
    echo -e "${_CLR_YELLOW}[WARN]${_CLR_RESET}  $*" >&2
}

log_error() {
    echo -e "${_CLR_RED}[ERROR]${_CLR_RESET} $*" >&2
}

log_ok() {
    echo -e "${_CLR_GREEN}[ OK ]${_CLR_RESET}  $*" >&2
}

# -----------------------------------------------------------------------------
# Helpers generals
# -----------------------------------------------------------------------------

# Escapament bàsic de caràcters especials HTML
# Ús: html_escape "text amb <caràcters> especials & cometes"
html_escape() {
    local text="$1"
    text="${text//&/&amp;}"
    text="${text//</&lt;}"
    text="${text//>/&gt;}"
    text="${text//\"/&quot;}"
    text="${text//\'/&#39;}"
    echo "${text}"
}

# Converteix una llista separada per salts de línia en ítems <li>
# Ús: list_to_html_items "$(echo -e "a\nb\nc")"
list_to_html_items() {
    local items="$1"
    local result=""
    while IFS= read -r item; do
        [[ -z "${item}" ]] && continue
        result+="<li>$(html_escape "${item}")</li>"$'\n'
    done <<< "${items}"
    echo "${result}"
}

# Retorna la data i hora actual en format ISO 8601
current_datetime_iso() {
    date '+%Y-%m-%d %H:%M:%S'
}
