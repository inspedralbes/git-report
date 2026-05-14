#!/usr/bin/env bash
# =============================================================================
# lib/git.sh — Funcions per recollir dades de repositoris git
# =============================================================================

# Cerca subdirectoris que siguin repositoris git (profunditat 1)
# Emet els paths acabats en NUL per a llegir-los amb seguretat
# Ús: while IFS= read -r -d '' dir; do ...; done < <(find_git_repos "/base")
find_git_repos() {
    local base_dir="$1"
    find "${base_dir}" -mindepth 1 -maxdepth 1 -type d -print0 | \
        while IFS= read -r -d '' dir; do
            if [[ -d "${dir}/.git" ]]; then
                printf '%s\0' "${dir}"
            fi
        done
}

# Fa git pull en un repositori, informa del resultat però no atura l'script
# Ús: pull_repo "/path/al/repo"
pull_repo() {
    local repo_dir="$1"
    local repo_name
    repo_name="$(basename "${repo_dir}")"

    log_info "  git pull: ${repo_name}"
    if git -C "${repo_dir}" pull --quiet 2>/dev/null; then
        log_ok "  ${repo_name} actualitzat"
    else
        log_warning "  ${repo_name}: git pull ha fallat (potser no té remote?)"
    fi
}

# Retorna el nom del repositori (nom del directori)
# Ús: get_repo_name "/path/al/repo"
get_repo_name() {
    basename "$1"
}

# Retorna una llista (un per línia) dels noms únics dels autors de commits
# Ús: get_commit_authors_names "/path/al/repo"
get_commit_authors_names() {
    local repo_dir="$1"
    git -C "${repo_dir}" log --all --format='%aN' | sort -u
}

# Retorna una llista (un per línia) dels emails únics dels autors de commits
# Ús: get_commit_authors_emails "/path/al/repo"
get_commit_authors_emails() {
    local repo_dir="$1"
    git -C "${repo_dir}" log --all --format='%aE' | sort -u
}

# Retorna les estadístiques per autor: commits, línies afegides i esborrades.
# Compta totes les branques. Merge commits inclosos al recompte de commits,
# però el seu diff no compta com a línies.
#
# Regles d'agrupació i filtratge:
#   - S'ignoren autors/correus que continguin "github" (bots de GitHub Actions,
#     Dependabot, etc.). La comprovació és case-insensitive.
#   - La clau d'agrupació és el correu electrònic. Si el mateix correu apareix
#     amb noms diferents, s'usa el primer nom vist cronològicament (el git log
#     per defecte és del més recent al més antic, per tant recorrem en ordre
#     invers i el primer nom que guardem és el més antic).
#
# Format de sortida — una línia per autor, camps separats per TAB:
#   NOM<TAB>EMAIL<TAB>COMMITS<TAB>LÍNIES_AFEGIDES<TAB>LÍNIES_ESBORRADES
#
# Ús: get_author_stats "/path/al/repo"
get_author_stats() {
    local repo_dir="$1"

    # Recollim el log en ordre cronològic invers (defecte de git log) i el
    # passem a awk. Cada commit emet una línia de capçalera:
    #   COMMIT_START<TAB>NOM<TAB>EMAIL
    # seguida de les línies --numstat del seu diff.
    #
    # awk s'encarrega de:
    #   1. Descartar qualsevol entrada on nom o correu contingui "github".
    #   2. Agrupar per correu (clau única).
    #   3. Conservar el primer nom vist per cada correu. Com que git log va
    #      del commit més recent al més antic, anem sobreescrivint el nom
    #      fins al final → l'últim nom escrit serà el del commit més antic,
    #      que és el "primer" nom cronològic.
    git -C "${repo_dir}" log --all \
        --format=$'COMMIT_START\t%aN\t%aE' \
        --numstat \
    | awk -F'\t' '
        /^COMMIT_START\t/ {
            author_name  = $2
            author_email = $3

            # Filtre: descartem si nom o correu contenen "github" (case-insensitive)
            if (tolower(author_name)  ~ /github/ ||
                tolower(author_email) ~ /github/) {
                skip = 1
                next
            }
            skip = 0

            # Agrupem per correu; guardem el nom contínuament →
            # al final quedará el del commit més antic (log va de nou a vell)
            email_to_name[author_email] = author_name
            commits[author_email]++
            next
        }
        # Línia numstat vàlida: primer camp és un número
        /^[0-9]/ {
            if (skip) next
            added[author_email]   += $1
            removed[author_email] += $2
            next
        }
        # Línies buides i fitxers binaris ("-") → ignorem
    END {
        for (email in commits) {
            printf "%s\t%s\t%d\t%d\t%d\n",
                email_to_name[email], email,
                commits[email],
                added[email]+0,
                removed[email]+0
        }
    }' | sort -t$'\t' -k1,1
}

# Retorna el nombre de dies diferents en què hi ha hagut almenys un commit
# (en qualsevol branca). Un dia amb 10 commits compta com 1.
# Ús: get_active_days "/path/al/repo"
get_active_days() {
    local repo_dir="$1"
    git -C "${repo_dir}" log --all --format='%as' | sort -u | wc -l | tr -d ' '
}
get_first_commit_date() {
    local repo_dir="$1"
    git -C "${repo_dir}" log --all --reverse --format='%as' | head -1
}

# Retorna la data de l'últim commit (format YYYY-MM-DD)
# Ús: get_last_commit_date "/path/al/repo"
get_last_commit_date() {
    local repo_dir="$1"
    git -C "${repo_dir}" log --all --format='%as' | head -1
}

# Retorna el nombre total de commits (comptant totes les branques)
# Ús: get_total_commits "/path/al/repo"
get_total_commits() {
    local repo_dir="$1"
    git -C "${repo_dir}" rev-list --all --count
}

# Retorna el nombre de branques locals
# Ús: get_branch_count "/path/al/repo"
get_branch_count() {
    local repo_dir="$1"
    git -C "${repo_dir}" branch --all | grep -v '^\s*$' | wc -l | tr -d ' '
}

# Calcula la mitjana de commits per dia
# - El rang va des del dia del primer commit fins al dia de l'últim (inclosos)
# - Si primer == últim, és 1 dia → retorna el nombre total de commits
# Ús: get_commits_per_day_avg "/path/al/repo"
get_commits_per_day_avg() {
    local repo_dir="$1"

    local first_date last_date total_commits
    first_date="$(get_first_commit_date "${repo_dir}")"
    last_date="$(get_last_commit_date "${repo_dir}")"
    total_commits="$(get_total_commits "${repo_dir}")"

    # Convertim les dates a timestamp Unix per calcular la diferència
    local first_ts last_ts
    first_ts="$(date -d "${first_date}" +%s 2>/dev/null || date -j -f '%Y-%m-%d' "${first_date}" +%s)"
    last_ts="$(date -d "${last_date}" +%s 2>/dev/null || date -j -f '%Y-%m-%d' "${last_date}" +%s)"

    local days_diff=$(( (last_ts - first_ts) / 86400 + 1 ))

    # Càlcul amb dos decimals via awk
    awk -v commits="${total_commits}" -v days="${days_diff}" \
        'BEGIN { printf "%.2f", commits / days }'
}

# Recull totes les dades d'un repositori i les retorna com un bloc de text
# delimitat que pot ser passat entre funcions.
# Format de sortida: clau=valor, una per línia, entre marcadors.
#
# Camp especial "author_stats":
#   Cada autor ocupa una entrada separada per ";;". Dins de cada entrada,
#   els camps van separats per TAB: NOM<TAB>EMAIL<TAB>COMMITS<TAB>AFEGIDES<TAB>ESBORRADES
#   Exemple: "Alice\talice@x.com\t12\t340\t80;;Bob\tbob@x.com\t5\t90\t20"
#
# Retorna la URL web del remote "origin" del repositori, normalitzada a https://
# Converteix SSH (git@github.com:org/repo.git) → https://github.com/org/repo
# Si no hi ha remote o no és GitHub/GitLab, retorna cadena buida.
# Ús: get_remote_url "/path/al/repo"
get_remote_url() {
    local repo_dir="$1"
    local url
    url="$(git -C "${repo_dir}" remote get-url origin 2>/dev/null || echo "")"
    [[ -z "${url}" ]] && echo "" && return

    # SSH: git@github.com:org/repo.git  →  https://github.com/org/repo
    if [[ "${url}" =~ ^git@([^:]+):(.+)$ ]]; then
        local host="${BASH_REMATCH[1]}"
        local path="${BASH_REMATCH[2]%.git}"
        echo "https://${host}/${path}"
        return
    fi

    # HTTPS amb .git final: https://github.com/org/repo.git  →  sense .git
    url="${url%.git}"
    echo "${url}"
}

# Retorna les línies afegides/esborrades per autor i per tipus de fitxer.
#
# Mateixa lògica d'agrupació que get_author_stats (clau = email, filtre github,
# nom = el del commit més antic). Només compta els fitxers de les extensions
# definides a TRACKED_EXTS.
#
# Format de sortida — una línia per combinació autor+extensió, camps per TAB:
#   EMAIL<TAB>EXT<TAB>LÍNIES_AFEGIDES<TAB>LÍNIES_ESBORRADES
#
# Ús: get_author_filetype_stats "/path/al/repo"
get_author_filetype_stats() {
    local repo_dir="$1"

    # Extensions que volem desglossar (en minúscules, sense punt)
    local TRACKED_EXTS="html css php md yaml yml js ts jsx tsx vue py java"

    git -C "${repo_dir}" log --all \
        --format=$'COMMIT_START\t%aN\t%aE' \
        --numstat \
    | awk -F'\t' -v tracked="${TRACKED_EXTS}" '
        BEGIN {
            # Construïm un set de extensions vàlides
            n = split(tracked, arr, " ")
            for (i = 1; i <= n; i++) valid_ext[arr[i]] = 1
        }

        /^COMMIT_START\t/ {
            author_name  = $2
            author_email = $3
            if (tolower(author_name)  ~ /github/ ||
                tolower(author_email) ~ /github/) {
                skip = 1; next
            }
            skip = 0
            email_to_name[author_email] = author_name
            next
        }

        # Línia numstat: added<TAB>removed<TAB>filepath
        /^[0-9]/ {
            if (skip) next
            added_n   = $1
            removed_n = $2
            filepath  = $3

            # Extensió: tot el que va després del darrer punt, en minúscules
            ext = filepath
            while ((pos = index(ext, ".")) > 0) ext = substr(ext, pos + 1)
            ext = tolower(ext)

            if (!(ext in valid_ext)) next

            key = author_email SUBSEP ext
            added_by_ext[key]   += added_n
            removed_by_ext[key] += removed_n
            next
        }

    END {
        for (key in added_by_ext) {
            split(key, parts, SUBSEP)
            email = parts[1]
            ext   = parts[2]
            printf "%s\t%s\t%d\t%d\n",
                email, ext,
                added_by_ext[key]+0,
                removed_by_ext[key]+0
        }
    }' | sort -t$'\t' -k1,1 -k2,2
}

# Ús: data="$(collect_repo_data "/path/al/repo")"
collect_repo_data() {
    local repo_dir="$1"

    local name first_date last_date total_commits branches avg_per_day active_days remote_url

    name="$(get_repo_name "${repo_dir}")"
    first_date="$(get_first_commit_date "${repo_dir}")"
    last_date="$(get_last_commit_date "${repo_dir}")"
    total_commits="$(get_total_commits "${repo_dir}")"
    branches="$(get_branch_count "${repo_dir}")"
    avg_per_day="$(get_commits_per_day_avg "${repo_dir}")"
    active_days="$(get_active_days "${repo_dir}")"
    remote_url="$(get_remote_url "${repo_dir}")"

    # Serialitzem les stats per autor: cada fila (TAB-separated) unida per 0x1E (ASCII Record Separator)
    # Usem un caràcter de control que mai apareixerà en noms ni correus
    local author_stats_flat
    author_stats_flat="$(get_author_stats "${repo_dir}" | tr '\n' $'\x1e' | sed $'s/\x1e$//')"

    # Estadístiques per autor i tipus de fitxer (email TAB ext TAB added TAB removed), sep 0x1E
    local author_filetype_stats_flat
    author_filetype_stats_flat="$(get_author_filetype_stats "${repo_dir}" | tr '\n' $'\x1e' | sed $'s/\x1e$//')"

    # Estadístiques de fitxers per tipus (ext TAB text|binary TAB n_files TAB n_lines), sep 0x1E
    local file_type_stats_flat
    file_type_stats_flat="$(get_file_type_stats "${repo_dir}" | tr '\n' $'\x1e' | sed $'s/\x1e$//')"

    # Rutes sospitoses (ruta TAB motiu), sep 0x1E
    local suspicious_paths_flat
    suspicious_paths_flat="$(get_suspicious_paths "${repo_dir}" | tr '\n' $'\x1e' | sed $'s/\x1e$//')"

    cat <<EOF
REPO_BEGIN
name=${name}
path=${repo_dir}
first_date=${first_date}
last_date=${last_date}
total_commits=${total_commits}
branches=${branches}
avg_per_day=${avg_per_day}
active_days=${active_days}
author_stats=${author_stats_flat}
file_type_stats=${file_type_stats_flat}
suspicious_paths=${suspicious_paths_flat}
author_filetype_stats=${author_filetype_stats_flat}
remote_url=${remote_url}
REPO_END
EOF
}

# =============================================================================
# Estadístiques de fitxers per tipus (extensió)
# =============================================================================
#
# Retorna estadístiques dels fitxers del working tree (HEAD), agrupats per extensió.
# Fitxers de text: recompte de fitxers i línies.
# Fitxers binaris (imatges, pdf, fonts, etc.): recompte de fitxers, sense línies.
#
# Format de sortida — una línia per extensió, camps separats per TAB:
#   EXTENSIÓ<TAB>text|binary<TAB>NUM_FITXERS<TAB>NUM_LÍNIES
#   (NUM_LÍNIES és 0 per a binaris)
#
# Ús: get_file_type_stats "/path/al/repo"
get_file_type_stats() {
    local repo_dir="$1"

    # Extensions binàries: array amb un element exacte per extensió (sense espais extraviats)
    local -a BINARY_EXTS=(
        png jpg jpeg gif bmp webp svg ico tiff tif
        pdf
        zip tar gz bz2 xz 7z rar
        woff woff2 ttf otf eot
        mp3 mp4 wav ogg avi mov webm
        exe dll so dylib bin
        db sqlite sqlite3
        psd ai sketch
        doc docx xls xlsx ppt pptx odt ods odp
    )

    # Lookup ràpid: string ":ext1:ext2:…:" — cerca amb [[ *:ext:* ]]
    local BIN_LOOKUP=":"
    for _e in "${BINARY_EXTS[@]}"; do BIN_LOOKUP="${BIN_LOOKUP}${_e}:"; done

    # Llistem tots els fitxers del HEAD, extraiem l'extensió (lowercase) i comptem
    git -C "${repo_dir}" ls-tree -r --name-only HEAD 2>/dev/null | \
    awk '
    {
        path = $0
        n = split(path, parts, "/")
        filename = parts[n]
        dotpos = 0
        for (i = 1; i <= length(filename); i++) {
            if (substr(filename, i, 1) == ".") dotpos = i
        }
        if (dotpos == 0 || dotpos == length(filename)) {
            ext = "(sense extensió)"
        } else {
            ext = tolower(substr(filename, dotpos + 1))
        }
        files[ext]++
    }
    END {
        for (ext in files) print ext "\t" files[ext]
    }' | \
    while IFS=$'\t' read -r ext count; do
        # Comprovació binari amb lookup de string — fiable per a qualsevol extensió
        if [[ "${BIN_LOOKUP}" == *":${ext}:"* ]]; then
            printf '%s\tbinary\t%s\t0\n' "${ext}" "${count}"
        else
            local lines
            lines=$(git -C "${repo_dir}" ls-tree -r --name-only HEAD 2>/dev/null | \
                awk -v ext="${ext}" '{ if (tolower($0) ~ ("\\." ext "$")) print $0 }' | \
                while IFS= read -r f; do
                    git -C "${repo_dir}" show "HEAD:${f}" 2>/dev/null | wc -l
                done | awk '{s+=$1} END {print s+0}')
            printf '%s\ttext\t%s\t%s\n' "${ext}" "${count}" "${lines}"
        fi
    done | sort -t$'\t' -k4,4rn -k1,1
    # Ordre: línies desc (binaris amb 0 queden al final), extensió asc com a desempat
}

# =============================================================================
# Detecció de carpetes/fitxers que no haurien d'estar al repositori
# =============================================================================
#
# Retorna les rutes sospitoses trobades dins del repositori, una per línia.
# Cada línia té format: RUTA<TAB>MOTIU
#
# Ús: get_suspicious_paths "/path/al/repo"
get_suspicious_paths() {
    local repo_dir="$1"

    # Llista de patrons sospitosos: nom<TAB>motiu
    local -a patterns=(
        "vendor	Dependencies de tercers (haurien d'estar en .gitignore)"
        "node_modules	Mòduls de Node.js (haurien d'estar en .gitignore)"
        "dist	Codi compilat/distribuïble (no s'hauria de pujar al repo)"
        "build	Codi compilat (no s'hauria de pujar al repo)"
        ".env	Fitxer d'entorn amb dades sensibles (credencials, secrets)"
        ".env.local	Fitxer d'entorn local amb dades sensibles"
        ".env.production	Fitxer d'entorn de producció amb dades sensibles"
        ".env.development	Fitxer d'entorn de desenvolupament amb dades sensibles"
        ".env.staging	Fitxer d'entorn d'staging amb dades sensibles"
        "*.env	Fitxer d'entorn amb possibles dades sensibles"
        ".DS_Store	Fitxer de metadades de macOS (no és codi)"
        "Thumbs.db	Fitxer de miniatures de Windows (no és codi)"
        "*.log	Fitxer de log (no s'hauria de versionar)"
        ".idea	Configuració de l'IDE IntelliJ/PhpStorm"
        ".vscode	Configuració local de VS Code"
        "*.sqlite	Base de dades SQLite (pot contenir dades sensibles)"
        "*.sqlite3	Base de dades SQLite (pot contenir dades sensibles)"
        "*.db	Base de dades local (pot contenir dades sensibles)"
        "__pycache__	Cache de Python (no s'hauria de versionar)"
        "*.pyc	Bytecode de Python compilat"
        ".sass-cache	Cache de SASS (no s'hauria de versionar)"
        "coverage	Informes de cobertura de tests"
        ".nyc_output	Sortida de nyc/Istanbul (cobertura de tests)"
        "*.min.js	JavaScript minificat (és codi generat)"
        "*.min.css	CSS minificat (és codi generat)"
        "*.map	Source map (és codi generat)"
        "composer.lock	Lockfile de Composer (polèmic; millor en .gitignore)"
        "package-lock.json	Lockfile de npm (polèmic; millor en .gitignore per a libs)"
        "yarn.lock	Lockfile de Yarn (polèmic; millor en .gitignore per a libs)"
        "*.pem	Certificat/clau privada (dades molt sensibles!)"
        "*.key	Fitxer de clau privada (dades molt sensibles!)"
        "*.p12	Certificat PKCS#12 (dades molt sensibles!)"
        "id_rsa	Clau privada SSH (dades molt sensibles!)"
        "id_ed25519	Clau privada SSH (dades molt sensibles!)"
        "secrets.yml	Fitxer de secrets (dades sensibles)"
        "secrets.yaml	Fitxer de secrets (dades sensibles)"
        "credentials.json	Fitxer de credencials (dades sensibles)"
        "wp-config.php	Configuració de WordPress amb credencials de BD"
        "config/database.php	Configuració de BD amb possibles credencials"
        ".htpasswd	Fitxer de contrasenyes d'Apache"
    )

    # Obtenim tots els fitxers i directoris del repositori (HEAD + tracked)
    local all_paths
    all_paths="$(git -C "${repo_dir}" ls-tree -r --name-only HEAD 2>/dev/null; \
                 git -C "${repo_dir}" ls-tree -r -d --name-only HEAD 2>/dev/null)"

    local found=""

    for pattern_line in "${patterns[@]}"; do
        local pattern motiu
        pattern="$(echo "${pattern_line}" | cut -d$'\t' -f1)"
        motiu="$(echo "${pattern_line}" | cut -d$'\t' -f2-)"

        # Comprovem si el patró coincideix amb alguna ruta del repositori
        local matches
        if [[ "${pattern}" == *"*"* ]]; then
            # Patró amb wildcard: usem bash globbing via grep
            local grep_pat
            grep_pat="$(echo "${pattern}" | sed 's/\*/.*/g')"
            matches="$(echo "${all_paths}" | grep -E "(^|/)${grep_pat}$" 2>/dev/null | head -5)"
        else
            # Patró exacte: cerca nom de directori o fitxer
            matches="$(echo "${all_paths}" | grep -E "(^|/)${pattern}(/|$)" 2>/dev/null | head -5)"
        fi

        if [[ -n "${matches}" ]]; then
            while IFS= read -r match; do
                [[ -z "${match}" ]] && continue
                found+="${match}"$'\t'"${motiu}"$'\n'
            done <<< "${matches}"
        fi
    done

    # Eliminem duplicats i ordenem
    echo "${found}" | sort -u | grep -v '^$'
}

# =============================================================================
# Extreu el valor d'un camp d'un bloc de dades de repositori
# =============================================================================
# Ús: get_field "name" "${repo_data_block}"
get_field() {
    local field="$1"
    local data="$2"
    echo "${data}" | grep "^${field}=" | cut -d'=' -f2-
}