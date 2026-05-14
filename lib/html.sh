#!/usr/bin/env bash
# =============================================================================
# lib/html.sh — Funcions per generar l'informe HTML
# =============================================================================

# Genera l'informe HTML complet a partir de la llista de blocs de dades
# Ús: generate_html_report "/path/informe.html" "${bloc1}" "${bloc2}" ...
generate_html_report() {
    local output_file="$1"
    shift
    local repo_data_blocks=("$@")

    local generated_at
    generated_at="$(current_datetime_iso)"

    {
        html_header "${generated_at}"

        for repo_data in "${repo_data_blocks[@]}"; do
            html_repo_card "${repo_data}"
        done

        html_footer "${generated_at}"
    } > "${output_file}"
}

# Genera la capçalera HTML (DOCTYPE, head, inici del body)
html_header() {
    local generated_at="$1"

    cat <<'HTMLEOF'
<!DOCTYPE html>
<html lang="ca">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Informe de Repositoris Git</title>
  <style>
    *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }

    body {
      font-family: 'Segoe UI', system-ui, -apple-system, sans-serif;
      background: #f0f2f5;
      color: #24292f;
      min-height: 100vh;
    }

    .page-header {
      background: linear-gradient(135deg, #1a1f2e 0%, #2d3748 100%);
      color: #fff;
      padding: 2.5rem 2rem 2rem;
      border-bottom: 3px solid #f6a623;
    }
    .page-header h1 { font-size: 2rem; font-weight: 700; letter-spacing: -0.5px; }
    .page-header h1 span { color: #f6a623; }
    .page-header .meta { margin-top: 0.5rem; font-size: 0.85rem; color: #a0aec0; }

    .container { max-width: 1100px; margin: 2rem auto; padding: 0 1.5rem; }

    .repo-card {
      background: #fff;
      border-radius: 10px;
      box-shadow: 0 1px 4px rgba(0,0,0,.08), 0 4px 16px rgba(0,0,0,.04);
      margin-bottom: 1.5rem;
      overflow: hidden;
      transition: box-shadow .2s;
    }
    .repo-card:hover {
      box-shadow: 0 4px 12px rgba(0,0,0,.12), 0 8px 24px rgba(0,0,0,.06);
    }

    .repo-card-header {
      background: linear-gradient(90deg, #2d3748, #4a5568);
      color: #fff;
      padding: 1rem 1.5rem;
      display: flex;
      align-items: center;
      gap: 0.75rem;
    }
    .repo-card-header .icon { font-size: 1.4rem; }
    .repo-card-header h2 { font-size: 1.2rem; font-weight: 600; letter-spacing: -0.3px; }
    .repo-card-header h2 a {
      color: inherit;
      text-decoration: none;
      border-bottom: 1px solid rgba(255,255,255,0.25);
      transition: border-color .15s, color .15s;
    }
    .repo-card-header h2 a:hover {
      color: #f6a623;
      border-bottom-color: #f6a623;
    }
    .repo-card-header h2 a .gh-icon {
      display: inline-block;
      vertical-align: middle;
      margin-left: 0.35rem;
      margin-bottom: 0.1rem;
      opacity: 0.55;
      font-size: 0.95rem;
      transition: opacity .15s;
    }
    .repo-card-header h2 a:hover .gh-icon { opacity: 1; }
    .repo-card-header .repo-path {
      margin-left: auto;
      font-size: 0.75rem;
      color: #a0aec0;
      font-family: 'Consolas', 'Courier New', monospace;
      max-width: 45%;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }
    .repo-card-header .repo-path a {
      color: inherit;
      text-decoration: none;
      border-bottom: 1px solid transparent;
      transition: color .15s, border-color .15s;
    }
    .repo-card-header .repo-path a:hover {
      color: #68d391;
      border-bottom-color: #68d391;
    }
    .repo-card-header .repo-path a .vsc-icon {
      margin-left: 0.3rem;
      opacity: 0.5;
      font-size: 0.8rem;
      transition: opacity .15s;
    }
    .repo-card-header .repo-path a:hover .vsc-icon { opacity: 1; }

    /* ── Fila de resum: taula amb columnes fixes per alinear entre targetes ── */
    .summary-table {
      width: 100%;
      border-collapse: collapse;
      table-layout: fixed;
    }
    .summary-table thead tr {
      background: #f7fafc;
      border-bottom: 2px solid #e2e8f0;
    }
    .summary-table th {
      padding: 0.55rem 1rem;
      font-size: 0.7rem;
      font-weight: 700;
      text-transform: uppercase;
      letter-spacing: 0.05em;
      color: #718096;
      text-align: center;
      border-right: 1px solid #e2e8f0;
    }
    .summary-table th:last-child { border-right: none; }
    .summary-table tbody td {
      padding: 0.75rem 1rem;
      text-align: center;
      font-size: 1.4rem;
      font-weight: 700;
      color: #1a202c;
      font-variant-numeric: tabular-nums;
      border-right: 1px solid #f0f4f8;
    }
    .summary-table tbody td:last-child { border-right: none; }
    .summary-table tbody td.date-cell {
      font-size: 0.9rem;
      font-weight: 600;
      color: #4a5568;
      font-variant-numeric: normal;
      font-family: 'Consolas', 'Courier New', monospace;
    }
    /* Separador visual entre bloc de mètriques i bloc de dates */
    .summary-table th.sep,
    .summary-table td.sep {
      border-left: 2px solid #cbd5e0;
    }

    /* ── Taula d'autors ───────────────────────────────────────── */
    .authors-section {
      padding: 0 1.5rem 1.25rem;
      border-top: 1px solid #e2e8f0;
    }
    .authors-section .section-label {
      font-size: 0.7rem;
      font-weight: 700;
      text-transform: uppercase;
      letter-spacing: 0.05em;
      color: #718096;
      display: block;
      padding: 0.75rem 0 0.5rem;
    }
    .authors-table { width: 100%; border-collapse: collapse; font-size: 0.88rem; }
    .authors-table thead tr { background: #edf2f7; }
    .authors-table th {
      text-align: left;
      padding: 0.45rem 0.75rem;
      font-size: 0.7rem;
      font-weight: 700;
      text-transform: uppercase;
      letter-spacing: 0.04em;
      color: #4a5568;
      border-bottom: 2px solid #e2e8f0;
    }
    .authors-table th.num { text-align: right; }
    .authors-table td {
      padding: 0.4rem 0.75rem;
      color: #2d3748;
      border-bottom: 1px solid #f0f4f8;
      vertical-align: middle;
    }
    .authors-table td.num {
      text-align: right;
      font-variant-numeric: tabular-nums;
      font-family: 'Consolas', 'Courier New', monospace;
    }
    .authors-table tbody tr:last-child td { border-bottom: none; }
    .authors-table tbody tr:hover td { background: #f7fafc; }
    .added   { color: #276749; font-weight: 600; }
    .removed { color: #9b2c2c; font-weight: 600; }

    .page-footer { text-align: center; padding: 2rem; font-size: 0.8rem; color: #a0aec0; }

    /* ── Taula de tipus de fitxers ────────────────────────────── */
    .filetypes-table { width: 100%; border-collapse: collapse; font-size: 0.88rem; }
    .filetypes-table thead tr { background: #edf2f7; }
    .filetypes-table th {
      text-align: left;
      padding: 0.45rem 0.75rem;
      font-size: 0.7rem;
      font-weight: 700;
      text-transform: uppercase;
      letter-spacing: 0.04em;
      color: #4a5568;
      border-bottom: 2px solid #e2e8f0;
    }
    .filetypes-table th.num { text-align: right; }
    .filetypes-table td {
      padding: 0.4rem 0.75rem;
      color: #2d3748;
      border-bottom: 1px solid #f0f4f8;
      vertical-align: middle;
    }
    .filetypes-table td.num {
      text-align: right;
      font-variant-numeric: tabular-nums;
      font-family: 'Consolas', 'Courier New', monospace;
    }
    .filetypes-table tbody tr:last-child td { border-bottom: none; }
    .filetypes-table tbody tr:hover td { background: #f7fafc; }
    .badge-text {
      display: inline-block;
      background: #ebf8ff;
      color: #2b6cb0;
      font-size: 0.65rem;
      font-weight: 700;
      text-transform: uppercase;
      padding: 0.1rem 0.4rem;
      border-radius: 3px;
      letter-spacing: 0.04em;
    }
    .badge-binary {
      display: inline-block;
      background: #f7fafc;
      color: #718096;
      font-size: 0.65rem;
      font-weight: 700;
      text-transform: uppercase;
      padding: 0.1rem 0.4rem;
      border-radius: 3px;
      letter-spacing: 0.04em;
    }
    .ext-name {
      font-family: 'Consolas', 'Courier New', monospace;
      font-weight: 600;
      color: #553c9a;
    }

    /* ── Avís de rutes sospitoses ─────────────────────────────── */
    .suspicious-section {
      padding: 0 1.5rem 1.25rem;
      border-top: 1px solid #fed7d7;
    }
    .suspicious-section .section-label {
      font-size: 0.7rem;
      font-weight: 700;
      text-transform: uppercase;
      letter-spacing: 0.05em;
      color: #c53030;
      display: block;
      padding: 0.75rem 0 0.5rem;
    }
    .suspicious-section .section-label::before { content: "⚠️  "; }
    .suspicious-banner {
      background: #fff5f5;
      border: 1px solid #feb2b2;
      border-radius: 6px;
      padding: 0.6rem 0.9rem;
      margin-bottom: 0.75rem;
      font-size: 0.82rem;
      color: #742a2a;
    }
    .suspicious-table { width: 100%; border-collapse: collapse; font-size: 0.85rem; }
    .suspicious-table th {
      text-align: left;
      padding: 0.4rem 0.75rem;
      font-size: 0.68rem;
      font-weight: 700;
      text-transform: uppercase;
      letter-spacing: 0.04em;
      color: #9b2c2c;
      border-bottom: 2px solid #fed7d7;
      background: #fff5f5;
    }
    .suspicious-table td {
      padding: 0.4rem 0.75rem;
      border-bottom: 1px solid #fff5f5;
      vertical-align: top;
    }
    .suspicious-table td.path-cell {
      font-family: 'Consolas', 'Courier New', monospace;
      font-size: 0.82rem;
      color: #c53030;
      font-weight: 600;
      white-space: nowrap;
      width: 35%;
    }
    .suspicious-table td.reason-cell { color: #4a5568; font-size: 0.82rem; }
    .suspicious-table tbody tr:last-child td { border-bottom: none; }
    .suspicious-table tbody tr:hover td { background: #fffafa; }

    /* ── Taula contribucions per tipus de fitxer ────────────────  */
    .authft-table { width: 100%; border-collapse: collapse; font-size: 0.85rem; }
    .authft-table thead tr { background: #edf2f7; }
    .authft-table th {
      padding: 0.45rem 0.6rem;
      font-size: 0.68rem;
      font-weight: 700;
      text-transform: uppercase;
      letter-spacing: 0.04em;
      color: #4a5568;
      border-bottom: 2px solid #e2e8f0;
      white-space: nowrap;
    }
    .authft-table th.num { text-align: center; }
    .authft-table td {
      padding: 0.35rem 0.6rem;
      color: #2d3748;
      border-bottom: 1px solid #f0f4f8;
      vertical-align: middle;
      font-size: 0.84rem;
    }
    .authft-table tbody tr:last-child td { border-bottom: none; }
    .authft-table tbody tr:hover td { background: #f7fafc; }
    /* Capçalera d'extensió vertical per estalviar amplada */
    .authft-table th.ext-head {
      text-align: center;
      padding-top: 0.6rem;
      padding-bottom: 0.6rem;
      min-width: 4.5rem;
    }
    /* Cel·la de dades: added en verd fosc, removed en vermell fosc */
    .authft-cell {
      text-align: center;
      font-family: 'Consolas', 'Courier New', monospace;
      font-size: 0.78rem;
      white-space: nowrap;
    }
    .authft-cell .a { color: #276749; font-weight: 600; display: block; }
    .authft-cell .r { color: #9b2c2c; font-weight: 600; display: block; }
    .authft-cell.empty { color: #cbd5e0; }
    .authft-author { font-weight: 600; color: #2d3748; }
    .authft-email  { font-size: 0.75rem; color: #718096; display: block; }

    @media (max-width: 700px) {
      .repo-card-header .repo-path { display: none; }
      .summary-table tbody td      { font-size: 1rem; padding: 0.5rem 0.4rem; }
      .summary-table th            { font-size: 0.62rem; padding: 0.4rem; }
    }

    /* ── Ordenació de taules ──────────────────────────────────── */
    .sortable th {
      cursor: pointer;
      user-select: none;
      position: relative;
      padding-right: 1.6rem !important;
      white-space: nowrap;
    }
    .sortable th:hover { background: #e2e8f0; }
    .sortable th::after {
      content: "⇅";
      position: absolute;
      right: 0.45rem;
      opacity: 0.3;
      font-size: 0.75em;
    }
    .sortable th.sort-asc::after  { content: "▲"; opacity: 0.8; }
    .sortable th.sort-desc::after { content: "▼"; opacity: 0.8; }
  </style>
</head>
<body>
HTMLEOF

    cat <<HTMLEOF
  <header class="page-header">
    <h1>📊 Informe de <span>Repositoris Git</span></h1>
    <p class="meta">Generat el ${generated_at}</p>
  </header>
  <main class="container">
HTMLEOF
}

# Genera la targeta HTML d'un repositori a partir del seu bloc de dades
html_repo_card() {
    local repo_data="$1"

    local name path first_date last_date total_commits branches avg_per_day active_days author_stats_flat author_filetype_stats_flat file_type_stats_flat suspicious_paths_flat remote_url

    name="$(get_field "name" "${repo_data}")"
    path="$(get_field "path" "${repo_data}")"
    first_date="$(get_field "first_date" "${repo_data}")"
    last_date="$(get_field "last_date" "${repo_data}")"
    total_commits="$(get_field "total_commits" "${repo_data}")"
    branches="$(get_field "branches" "${repo_data}")"
    avg_per_day="$(get_field "avg_per_day" "${repo_data}")"
    active_days="$(get_field "active_days" "${repo_data}")"
    author_stats_flat="$(get_field "author_stats" "${repo_data}")"
    file_type_stats_flat="$(get_field "file_type_stats" "${repo_data}")"
    suspicious_paths_flat="$(get_field "suspicious_paths" "${repo_data}")"
    author_filetype_stats_flat="$(get_field "author_filetype_stats" "${repo_data}")"
    remote_url="$(get_field "remote_url" "${repo_data}")"

    local authors_table_rows
    authors_table_rows="$(author_stats_to_html_rows "${author_stats_flat}")"

    local file_type_table_rows
    file_type_table_rows="$(file_type_stats_to_html_rows "${file_type_stats_flat}")"

    local suspicious_html
    suspicious_html="$(suspicious_paths_to_html "${suspicious_paths_flat}")"

    local authft_html
    authft_html="$(author_filetype_stats_to_html "${author_filetype_stats_flat}" "${author_stats_flat}")"

    local name_esc path_esc remote_url_esc name_linked path_linked
    name_esc="$(html_escape "${name}")"
    path_esc="$(html_escape "${path}")"
    remote_url_esc="$(html_escape "${remote_url}")"

    # Nom: enllaç a GitHub si hi ha remote_url, en cas contrari text pla
    if [[ -n "${remote_url}" ]]; then
        name_linked="<a href=\"${remote_url_esc}\" target=\"_blank\" rel=\"noopener\" title=\"Obrir a GitHub\">${name_esc}<svg class=\"gh-icon\" viewBox=\"0 0 16 16\" width=\"14\" height=\"14\" fill=\"currentColor\" aria-hidden=\"true\"><path d=\"M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.013 8.013 0 0016 8c0-4.42-3.58-8-8-8z\"/></svg></a>"
    else
        name_linked="${name_esc}"
    fi

    # Ruta: protocol vscode://file/RUTA per obrir la carpeta directament al VS Code
    path_linked="<a href=\"vscode://file/${path_esc}\" title=\"Obrir a VS Code\">${path_esc}<svg class=\"vsc-icon\" viewBox=\"0 0 24 24\" width=\"13\" height=\"13\" fill=\"currentColor\" aria-hidden=\"true\"><path d=\"M23.15 2.587L18.21.21a1.494 1.494 0 0 0-1.705.29l-9.46 8.63-4.12-3.128a.999.999 0 0 0-1.276.057L.327 7.261A1 1 0 0 0 .326 8.74L3.899 12 .326 15.26a1 1 0 0 0 .001 1.479L1.65 17.94a.999.999 0 0 0 1.276.057l4.12-3.128 9.46 8.63a1.492 1.492 0 0 0 1.704.29l4.942-2.377A1.5 1.5 0 0 0 24 19.983V4.017a1.5 1.5 0 0 0-.85-1.43zm-5.146 14.861L10.826 12l7.178-5.448v10.896z\"/></svg></a>"

    cat <<HTMLEOF
    <article class="repo-card">
      <div class="repo-card-header">
        <span class="icon">📁</span>
        <h2>${name_linked}</h2>
        <span class="repo-path" title="${path_esc}">${path_linked}</span>
      </div>

      <table class="summary-table">
        <thead>
          <tr>
            <th>Commits totals</th>
            <th>Branques</th>
            <th>Commits / dia</th>
            <th>Dies amb commits</th>
            <th class="sep">Primer commit</th>
            <th>Últim commit</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td>$(html_escape "${total_commits}")</td>
            <td>$(html_escape "${branches}")</td>
            <td>$(html_escape "${avg_per_day}")</td>
            <td>$(html_escape "${active_days}")</td>
            <td class="date-cell sep">$(html_escape "${first_date}")</td>
            <td class="date-cell">$(html_escape "${last_date}")</td>
          </tr>
        </tbody>
      </table>

      <div class="authors-section">
        <span class="section-label">Contribucions per autor</span>
        <table class="authors-table">
          <thead>
            <tr>
              <th>Autor</th>
              <th>Correu</th>
              <th class="num">Commits</th>
              <th class="num">Línies afegides</th>
              <th class="num">Línies esborrades</th>
            </tr>
          </thead>
          <tbody>
${authors_table_rows}
          </tbody>
        </table>
      </div>

      <div class="authors-section">
        <span class="section-label">Fitxers per tipus</span>
        <table class="filetypes-table sortable" id="ft-${name_esc}">
          <thead>
            <tr>
              <th data-col="0" data-type="str">Extensió</th>
              <th data-col="1" data-type="str">Tipus</th>
              <th data-col="2" data-type="num" class="num">Fitxers</th>
              <th data-col="3" data-type="num" class="num sort-desc">Línies de text</th>
            </tr>
          </thead>
          <tbody>
${file_type_table_rows}
          </tbody>
        </table>
      </div>

${authft_html}
${suspicious_html}
    </article>
HTMLEOF
}

# Genera el peu de pàgina HTML i tanca les etiquetes
html_footer() {
    local generated_at="$1"
    cat <<HTMLEOF
  </main>
  <footer class="page-footer">
    <p>Informe generat automàticament el ${generated_at}</p>
  </footer>
  <script>
  (function () {
    // Inicialitzem totes les taules amb classe "sortable"
    document.querySelectorAll('table.sortable').forEach(function (table) {
      var headers = table.querySelectorAll('thead th');

      // Determinem la columna i direcció inicials a partir de la classe del th
      var initCol = -1, initDir = 'desc';
      headers.forEach(function (th, i) {
        if (th.classList.contains('sort-desc')) { initCol = i; initDir = 'desc'; }
        else if (th.classList.contains('sort-asc'))  { initCol = i; initDir = 'asc';  }
      });

      // Estat actual de l'ordenació
      var state = { col: initCol, dir: initDir };

      // Funció que ordena la taula per una columna donada
      function sortTable(colIdx, dir) {
        var tbody = table.querySelector('tbody');
        var rows  = Array.from(tbody.querySelectorAll('tr'));
        var th    = headers[colIdx];
        var type  = th ? (th.dataset.type || 'str') : 'str';

        rows.sort(function (a, b) {
          var ca = a.cells[colIdx] ? a.cells[colIdx].textContent.trim() : '';
          var cb = b.cells[colIdx] ? b.cells[colIdx].textContent.trim() : '';

          // Netegem prefixos de les cel·les d'autor (+/−) i guions
          ca = ca.replace(/^[+−−]/, '').replace(/^—$/, '-1');
          cb = cb.replace(/^[+−−]/, '').replace(/^—$/, '-1');

          var va, vb;
          if (type === 'num') {
            va = parseFloat(ca.replace(/[^0-9.\-]/g, '')) || -1;
            vb = parseFloat(cb.replace(/[^0-9.\-]/g, '')) || -1;
          } else {
            va = ca.toLowerCase();
            vb = cb.toLowerCase();
          }

          if (va < vb) return dir === 'asc' ? -1 :  1;
          if (va > vb) return dir === 'asc' ?  1 : -1;
          return 0;
        });

        rows.forEach(function (r) { tbody.appendChild(r); });

        // Actualitzem les classes dels headers
        headers.forEach(function (h) {
          h.classList.remove('sort-asc', 'sort-desc');
        });
        if (th) th.classList.add(dir === 'asc' ? 'sort-asc' : 'sort-desc');
      }

      // Aplicació de l'ordenació inicial
      if (initCol >= 0) sortTable(initCol, initDir);

      // Listeners de clic per a cada capçalera
      headers.forEach(function (th, i) {
        th.addEventListener('click', function () {
          var newDir;
          if (state.col === i) {
            newDir = state.dir === 'asc' ? 'desc' : 'asc';
          } else {
            // Nova columna: numèrica → desc per defecte; text → asc
            newDir = (th.dataset.type === 'num') ? 'desc' : 'asc';
          }
          state.col = i;
          state.dir = newDir;
          sortTable(i, newDir);
        });
      });
    });
  })();
  </script>
</body>
</html>
HTMLEOF
}

# Genera la secció HTML de contribucions per autor i tipus de fitxer.
# Paràmetres:
#   $1  author_filetype_stats_flat  — entrades sep 0x1E: EMAIL<TAB>EXT<TAB>added<TAB>removed
#   $2  author_stats_flat           — entrades sep 0x1E: NOM<TAB>EMAIL<TAB>... (per al nom de l'autor)
#
# Retorna cadena buida si no hi ha dades.
author_filetype_stats_to_html() {
    local flat="$1"
    local authors_flat="$2"
    [[ -z "${flat}" ]] && return

    # Extensions que mostrarem (ordre de les columnes); han de coincidir amb TRACKED_EXTS de git.sh
    # Aquí posem les que l'usuari va demanar explícitament; les altres (js,ts...) s'oculten
    local -a SHOW_EXTS=(html css php md yaml yml js ts jsx tsx vue py java)

    # ---------------------------------------------------------------
    # Pas 1: llegim totes les entrades i construïm mapes bash
    #   data[email,ext] = "added:removed"
    #   emails[]        = llista d'emails únics (ordre d'aparició)
    # ---------------------------------------------------------------
    declare -A data
    declare -A seen_email
    local -a emails=()
    local -a exts_found=()
    declare -A seen_ext

    while IFS= read -r -d $'\x1e' entry; do
        [[ -z "${entry}" ]] && continue
        local em ex ad rm
        IFS=$'\t' read -r em ex ad rm <<< "${entry}"
        data["${em},${ex}"]="${ad}:${rm}"
        if [[ -z "${seen_email[${em}]+x}" ]]; then
            seen_email["${em}"]=1
            emails+=("${em}")
        fi
        if [[ -z "${seen_ext[${ex}]+x}" ]]; then
            seen_ext["${ex}"]=1
            exts_found+=("${ex}")
        fi
    done <<< "${flat}"$'\x1e'

    [[ ${#emails[@]} -eq 0 ]] && return

    # ---------------------------------------------------------------
    # Pas 2: filtrem SHOW_EXTS per mostrar només les que tenen dades
    # ---------------------------------------------------------------
    local -a active_exts=()
    for ex in "${SHOW_EXTS[@]}"; do
        if [[ -n "${seen_ext[${ex}]+x}" ]]; then
            active_exts+=("${ex}")
        fi
    done

    [[ ${#active_exts[@]} -eq 0 ]] && return

    # ---------------------------------------------------------------
    # Pas 3: construïm un mapa email→nom des de author_stats_flat
    # ---------------------------------------------------------------
    declare -A email_to_name
    while IFS= read -r -d $'\x1e' entry; do
        [[ -z "${entry}" ]] && continue
        local nm em
        IFS=$'\t' read -r nm em _ <<< "${entry}"
        email_to_name["${em}"]="${nm}"
    done <<< "${authors_flat}"$'\x1e'

    # ---------------------------------------------------------------
    # Pas 4: generem el HTML
    # ---------------------------------------------------------------
    local html=""

    # Capçalera de la taula
    local thead_exts=""
    for ex in "${active_exts[@]}"; do
        thead_exts+="              <th class=\"ext-head num\">$(html_escape ".${ex}")</th>"$'\n'
    done

    html+=$'\n'
    html+='      <div class="authors-section">'$'\n'
    html+='        <span class="section-label">Contribucions per tipus de fitxer</span>'$'\n'
    html+='        <table class="authft-table">'$'\n'
    html+='          <thead>'$'\n'
    html+='            <tr>'$'\n'
    html+='              <th>Autor</th>'$'\n'
    html+="${thead_exts}"
    html+='            </tr>'$'\n'
    html+='          </thead>'$'\n'
    html+='          <tbody>'$'\n'

    # Files per autor
    for em in "${emails[@]}"; do
        local name_esc_a
        name_esc_a="$(html_escape "${email_to_name[${em}]:-${em}}")"
        local email_esc
        email_esc="$(html_escape "${em}")"

        html+='            <tr>'$'\n'
        html+="              <td class=\"authft-author\">${name_esc_a}<span class=\"authft-email\">${email_esc}</span></td>"$'\n'

        for ex in "${active_exts[@]}"; do
            local val="${data[${em},${ex}]:-}"
            if [[ -z "${val}" ]]; then
                html+='              <td class="authft-cell empty">·</td>'$'\n'
            else
                local ad rm
                IFS=':' read -r ad rm <<< "${val}"
                html+="              <td class=\"authft-cell\"><span class=\"a\">+${ad}</span><span class=\"r\">−${rm}</span></td>"$'\n'
            fi
        done

        html+='            </tr>'$'\n'
    done

    html+='          </tbody>'$'\n'
    html+='        </table>'$'\n'
    html+='      </div>'

    echo "${html}"
}

# Converteix el camp serialitzat "author_stats" en files <tr>
# Format: entrades separades per 0x1E; cada entrada: NOM<TAB>EMAIL<TAB>COMMITS<TAB>AFEGIDES<TAB>ESBORRADES
author_stats_to_html_rows() {
    local flat="$1"
    local result=""

    while IFS= read -r -d $'\x1e' entry; do
        [[ -z "${entry}" ]] && continue

        local author_name author_email commits added removed
        IFS=$'\t' read -r author_name author_email commits added removed <<< "${entry}"

        result+="            <tr>"$'\n'
        result+="              <td>$(html_escape "${author_name}")</td>"$'\n'
        result+="              <td>$(html_escape "${author_email}")</td>"$'\n'
        result+="              <td class=\"num\">$(html_escape "${commits}")</td>"$'\n'
        result+="              <td class=\"num added\">+$(html_escape "${added}")</td>"$'\n'
        result+="              <td class=\"num removed\">−$(html_escape "${removed}")</td>"$'\n'
        result+="            </tr>"$'\n'
    done <<< "${flat}"$'\x1e'
    echo "${result}"
}

# Converteix el camp serialitzat "file_type_stats" en files <tr>
# Format: entrades sep per 0x1E; cada entrada: EXT<TAB>text|binary<TAB>N_FILES<TAB>N_LINES
file_type_stats_to_html_rows() {
    local flat="$1"
    local result=""

    while IFS= read -r -d $'\x1e' entry; do
        [[ -z "${entry}" ]] && continue

        local ext kind n_files n_lines
        IFS=$'\t' read -r ext kind n_files n_lines <<< "${entry}"

        local badge lines_cell
        if [[ "${kind}" == "binary" ]]; then
            badge='<span class="badge-binary">binari</span>'
            lines_cell='<td class="num" style="color:#a0aec0;">—</td>'
        else
            badge='<span class="badge-text">text</span>'
            lines_cell="<td class=\"num\">$(html_escape "${n_lines}")</td>"
        fi

        result+="            <tr>"$'\n'
        result+="              <td><span class=\"ext-name\">.$(html_escape "${ext}")</span></td>"$'\n'
        result+="              <td>${badge}</td>"$'\n'
        result+="              <td class=\"num\">$(html_escape "${n_files}")</td>"$'\n'
        result+="              ${lines_cell}"$'\n'
        result+="            </tr>"$'\n'
    done <<< "${flat}"$'\x1e'
    echo "${result}"
}

# Converteix el camp serialitzat "suspicious_paths" en bloc HTML d'avís
# Format: entrades sep per 0x1E; cada entrada: RUTA<TAB>MOTIU
# Si no hi ha entrades, retorna cadena buida (no s'afegeix cap secció)
suspicious_paths_to_html() {
    local flat="$1"
    [[ -z "${flat}" ]] && return

    local rows=""
    local count=0

    while IFS= read -r -d $'\x1e' entry; do
        [[ -z "${entry}" ]] && continue
        count=$((count + 1))

        local ruta motiu
        IFS=$'\t' read -r ruta motiu <<< "${entry}"

        rows+="            <tr>"$'\n'
        rows+="              <td class=\"path-cell\">$(html_escape "${ruta}")</td>"$'\n'
        rows+="              <td class=\"reason-cell\">$(html_escape "${motiu}")</td>"$'\n'
        rows+="            </tr>"$'\n'
    done <<< "${flat}"$'\x1e'

    [[ ${count} -eq 0 ]] && return

    cat <<HTMLEOF

      <div class="suspicious-section">
        <span class="section-label">Contingut que no hauria d'estar al repositori</span>
        <div class="suspicious-banner">
          S'han detectat <strong>${count}</strong> element(s) que normalment no s'haurien de versionar. Revisa'ls i considera afegir-los al fitxer <code>.gitignore</code>.
        </div>
        <table class="suspicious-table">
          <thead>
            <tr>
              <th>Ruta</th>
              <th>Motiu</th>
            </tr>
          </thead>
          <tbody>
${rows}
          </tbody>
        </table>
      </div>
HTMLEOF
}