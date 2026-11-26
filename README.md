# learning-mlops

Travaux pratiques du module MLOps — [cours elomedah/ia, 04-mlops/01-intro](https://github.com/elomedah/ia/tree/main/04-mlops/01-intro).

## Contenu

```text
learning-mlops/
├── .devcontainer/devcontainer.json # Codespace : Docker-in-Docker + lancement auto du setup
├── .gitignore                      # Python + data/ + models/ (non versionnés)
├── scripts/codespace_setup.sh      # labs 02/03 + exécution des notebooks
├── environment.yml                 # environnement Conda « mlops »
├── 01-intro/reponses-cours.md      # réponses aux activités A–D et restitution de cours.md
├── notebooks/
│   └── 04-read-parquet.ipynb       # TP 04 : lecture Parquet + exercice multi-mois
└── 05-duration-prediction.ipynb    # TP 05 : prédiction de la durée d'un trajet
```

## Démarrer dans GitHub Codespaces (labs 02 et 03)

**Code → Codespaces → Create codespace on main.** À la création, le Codespace lance automatiquement `scripts/codespace_setup.sh`, qui :

1. installe Anaconda, en vérifiant son empreinte SHA-256 ;
2. crée l'environnement Conda `mlops` à partir de `environment.yml` ;
3. vérifie Docker : `docker version`, `docker compose version` et `docker run --rm hello-world` (Docker-in-Docker via `.devcontainer/`) ;
4. exécute les notebooks 04 et 05, puis pousse les résultats.

Pour le relancer à la main : `bash scripts/codespace_setup.sh`.

## Reproduire

```bash
conda env create -f environment.yml
conda activate mlops
python -m ipykernel install --user --name mlops --display-name "Python (mlops)"
jupyter lab
```

- **TP 04** télécharge lui-même les fichiers TLC de janvier et février 2021 dans `data/`.
- **TP 05** utilise `data/yellow_tripdata_2026-05.parquet` (fourni par le cours). S'il est absent, le notebook le télécharge depuis le dépôt du cours.

## TP 04 : exercice « lire plusieurs mois »

Le code parcourt tous les fichiers `data/yellow_tripdata_*.parquet`, ajoute une colonne `source_month` (déduite du nom du fichier), concatène le tout et vérifie que le total des lignes est égal à la somme des fichiers. Aucun mois n'est codé en dur : un nouveau fichier mensuel est pris en compte automatiquement.

## TP 05 : résultats

Données : mai 2026, trajets de 1 à 60 min, échantillon de 200 000 trajets (`random_state=42`), découpage chronologique 80/20. Variables : `PU_DO` (couple zone de départ / zone d'arrivée) et `trip_distance`.

| Modèle | Paramètres | RMSE validation (min) |
| --- | --- | --- |
| **XGBoost** | n_estimators=100, **max_depth=10**, lr=0.1 | **6,414** |
| XGBoost | n_estimators=100, max_depth=6, lr=0.1 | 6,472 |
| LinearRegression | – | 6,653 |
| Lasso | alpha=0.001 | 7,877 |
| Lasso | alpha=0.01 | 10,517 |
| Lasso | alpha=0.1 | 10,978 |

**Modèle retenu : XGBoost `max_depth=10`**. C'est la RMSE la plus faible, sans surapprentissage visible (RMSE d'entraînement 6,66). Le gain par rapport à `max_depth=6` reste faible (≈ 0,06 min). Le Lasso est pénalisé par la régularisation L1, qui supprime presque tous les couples `PU_DO` : avec `alpha=0.1`, il ne garde qu'un seul coefficient non nul. Le modèle et son `DictVectorizer` sont enregistrés dans `models/duration_model.bin`, qui n'est pas versionné.

Pour reproduire un essai, il faut conserver : le fichier de données et son empreinte SHA-256, les filtres et l'échantillonnage (avec la graine), la règle de découpage, l'encodeur, l'algorithme et tous ses hyperparamètres, la métrique, le commit du code et les versions des bibliothèques. Le détail se trouve à la section 15.6 du notebook. Au chapitre suivant, MLflow enregistrera ces informations automatiquement.

### Note technique

Avec SciPy ≥ 1.15, `DictVectorizer` produit des indices creux en 64 bits, que `Lasso` refuse. Le notebook convertit donc la matrice en indices 32 bits (étape 8).
