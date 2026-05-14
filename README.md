# git-report — Generador d'informes HTML per a repositoris Git

## Estructura del projecte

```
git-report/
├── git-report.sh          ← Punt d'entrada principal
├── lib/
│   ├── utils.sh           ← Funcions utilitàries (logging, escapament HTML, etc.)
│   ├── git.sh             ← Funcions per llegir dades dels repositoris
│   └── html.sh            ← Funcions per generar l'HTML de l'informe
├── informe.html           ← Fitxer generat (s'actualitza a cada execució)
└── README.md
```

## Ús

```bash
Ús: git-report.sh [OPCIONS]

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
  git-report.sh
  git-report.sh -d /home/prof/projectes
  git-report.sh -d ~/repos -o /tmp/informe.html
  git-report.sh -d ~/repos -p -o resultats.html


```



## Com extendre l'script

### Afegir una nova dada de cada repositori

1. **`lib/git.sh`** — Afegeix una funció `get_nova_dada()` que rebi `repo_dir` i retorni el valor.
2. **`lib/git.sh`** → `collect_repo_data()` — Crida la nova funció i afegeix la línia `nova_dada=${valor}` al bloc `cat <<EOF`.
3. **`lib/html.sh`** → `html_repo_card()` — Llegeix el camp amb `get_field "nova_dada"` i afegeix-lo a l'HTML.

### Afegir una nova secció a la targeta HTML

Edita `html_repo_card()` a `lib/html.sh`. Pots afegir:
- Un nou `<div class="data-block">` al `.repo-card-body` per a informació textual
- Un nou `<div class="metric-pill">` al `.metrics-row` per a mètriques numèriques

## Dades actuals per repositori

| Camp                  | Descripció                                         |
|----------------------|----------------------------------------------------|
| Nom                  | Nom del directori del repositori                   |
| Autors (noms)        | Llista única de noms dels autors de commits        |
| Autors (correus)     | Llista única de correus dels autors de commits     |
| Primer commit        | Data del commit més antic (YYYY-MM-DD)             |
| Últim commit         | Data del commit més recent (YYYY-MM-DD)            |
| Commits totals       | Nombre total de commits de totes les branques      |
| Branques             | Nombre de branques (locals i remotes)              |
| Commits / dia        | Mitjana de commits per dia (primer↔últim dia)      |
