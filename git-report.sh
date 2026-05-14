#!/usr/bin/env bash
# =============================================================================
# git-report.sh — Punt d'entrada principal
# Genera un informe HTML de tots els repositoris git en subdirectoris.
#
# Ús:
#   ./git-report.sh [OPCIONS]
#
# Opcions:
#   -d DIR   Directori base on cercar repositoris git  (defecte: directori actual)
#   -o FILE  Fitxer HTML de sortida                    (defecte: ./informe.html)
#   -p       Fa git pull de tots els repos abans d'informar
#   -h       Mostra aquesta ajuda
#
# Exemples:
#   ./git-report.sh
#   ./git-report.sh -d /home/prof/projectes -o /tmp/informe.html
#   ./git-report.sh -d ~/repos -p
# =============================================================================

set -euo pipefail
IFS=$'\n\t'

# Directori on es troba aquest script (per carregar les llibreries)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

source "${SCRIPT_DIR}/lib/utils.sh"
source "${SCRIPT_DIR}/lib/git.sh"
source "${SCRIPT_DIR}/lib/html.sh"

# -----------------------------------------------------------------------------
# Ajuda
# -----------------------------------------------------------------------------
usage() {
    cat <<USAGE
Ús: $(basename "$0") [OPCIONS]

Genera un informe HTML amb estadístiques de tots els repositoris git
que es trobin com a subdirectoris del directori base indicat.

Opcions:
  -d DIR   Directori base on cercar repositoris git
           (per defecte: directori actual)
  -o FILE  Fitxer HTML de sortida
           (per defecte: informe.html al directori actual)
  -p       Fa git pull de tots els repositoris abans de generar l'informe
  -h       Mostra aquesta ajuda i surt

Exemples:
  $(basename "$0")
  $(basename "$0") -d /home/prof/projectes
  $(basename "$0") -d ~/repos -o /tmp/informe.html
  $(basename "$0") -d ~/repos -p -o resultats.html
USAGE
}

# -----------------------------------------------------------------------------
# Parseig d'opcions
# -----------------------------------------------------------------------------
REPOS_BASE_DIR=""
OUTPUT_FILE=""
DO_PULL=false

while getopts ":d:o:ph" opt; do
    case "${opt}" in
        d)  REPOS_BASE_DIR="${OPTARG}" ;;
        o)  OUTPUT_FILE="${OPTARG}" ;;
        p)  DO_PULL=true ;;
        h)  usage; exit 0 ;;
        :)  log_error "L'opció -${OPTARG} requereix un argument"; echo ""; usage; exit 1 ;;
        \?) log_error "Opció desconeguda: -${OPTARG}"; echo ""; usage; exit 1 ;;
    esac
done
shift $((OPTIND - 1))

# Arguments posicionals sobrants → error
if [[ $# -gt 0 ]]; then
    log_error "Arguments inesperats: $*"
    echo ""
    usage
    exit 1
fi

# Apliquem valors per defecte i anotem l'origen al log
if [[ -z "${REPOS_BASE_DIR}" ]]; then
    REPOS_BASE_DIR="$(pwd)"
    REPOS_BASE_DIR_SRC="(per defecte: directori actual)"
else
    REPOS_BASE_DIR="$(cd "${REPOS_BASE_DIR}" && pwd)"   # ruta absoluta
    REPOS_BASE_DIR_SRC="(especificat amb -d)"
fi

if [[ -z "${OUTPUT_FILE}" ]]; then
    OUTPUT_FILE="$(pwd)/informe.html"
    OUTPUT_FILE_SRC="(per defecte: directori actual)"
else
    # Si és relativa, la fem absoluta respecte al directori actual
    if [[ "${OUTPUT_FILE}" != /* ]]; then
        OUTPUT_FILE="$(pwd)/${OUTPUT_FILE}"
    fi
    OUTPUT_FILE_SRC="(especificat amb -o)"
fi

# -----------------------------------------------------------------------------
# Principal
# -----------------------------------------------------------------------------
main() {
    log_info "Inici de la generació de l'informe git"
    log_info "Directori base  : ${REPOS_BASE_DIR} ${REPOS_BASE_DIR_SRC}"
    log_info "Fitxer de sortida: ${OUTPUT_FILE} ${OUTPUT_FILE_SRC}"

    local repos=()
    while IFS= read -r -d '' repo_dir; do
        repos+=("${repo_dir}")
    done < <(find_git_repos "${REPOS_BASE_DIR}")

    if [[ ${#repos[@]} -eq 0 ]]; then
        log_warning "No s'ha trobat cap repositori git a '${REPOS_BASE_DIR}'"
        exit 0
    fi

    log_info "S'han trobat ${#repos[@]} repositoris"

    if [[ "${DO_PULL}" == true ]]; then
        log_info "Actualitzant repositoris (git pull)..."
        for repo_dir in "${repos[@]}"; do
            pull_repo "${repo_dir}"
        done
    fi

    local all_repo_data=()
    for repo_dir in "${repos[@]}"; do
        log_info "Processant: $(basename "${repo_dir}")"
        local repo_data
        repo_data="$(collect_repo_data "${repo_dir}")"
        all_repo_data+=("${repo_data}")
    done

    log_info "Generant l'informe HTML..."
    generate_html_report "${OUTPUT_FILE}" "${all_repo_data[@]}"

    log_info "Informe generat correctament: ${OUTPUT_FILE}"
}

main
