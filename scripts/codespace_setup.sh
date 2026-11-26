#!/usr/bin/env bash
# Labs 02 + 03 + exécution des notebooks, entièrement dans GitHub Codespaces.
# Usage (depuis la racine du dépôt, dans le terminal du Codespace) :
#   bash scripts/codespace_setup.sh
# Le script peut être relancé : les étapes déjà faites sont sautées.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
CONDA_DIR="$HOME/anaconda3"
INSTALLER="Anaconda3-2025.12-2-Linux-x86_64.sh"
ENV_NAME="mlops"

step() { echo; echo "=================== $*"; }

# ---------------------------------------------------------------- Lab 02
step "Lab 02 — 1/4 Vérification du dépôt et de l'architecture"
pwd
git status --short --branch
ARCH="$(uname -m)"
echo "Architecture : $ARCH"
[ "$ARCH" = "x86_64" ] || { echo "Ce script prévoit x86_64 (architecture des Codespaces)."; exit 1; }

step "Lab 02 — 2/4 Installation d'Anaconda"
if [ -x "$CONDA_DIR/bin/conda" ]; then
  echo "Anaconda déjà installé dans $CONDA_DIR"
else
  cd /tmp
  [ -f "$INSTALLER" ] || wget -q --show-progress "https://repo.anaconda.com/archive/$INSTALLER"
  LOCAL_SHA="$(sha256sum "$INSTALLER" | cut -d' ' -f1)"
  OFFICIAL_SHA="$(curl -s https://repo.anaconda.com/archive/ | grep -A4 "$INSTALLER" | grep -oE '[0-9a-f]{64}' | head -1 || true)"
  echo "Empreinte locale   : $LOCAL_SHA"
  echo "Empreinte officielle : ${OFFICIAL_SHA:-introuvable}"
  if [ -n "$OFFICIAL_SHA" ] && [ "$LOCAL_SHA" != "$OFFICIAL_SHA" ]; then
    echo "Empreintes différentes : installateur corrompu, arrêt."; rm -f "$INSTALLER"; exit 1
  fi
  # -b : installation sans questions = acceptation des conditions d'Anaconda
  bash "$INSTALLER" -b -p "$CONDA_DIR"
  rm -f "$INSTALLER"
  cd - >/dev/null
fi
"$CONDA_DIR/bin/conda" init bash >/dev/null
eval "$("$CONDA_DIR/bin/conda" shell.bash hook)"
conda --version
# Conditions d'utilisation des canaux Anaconda (demandées par les versions récentes de conda)
conda tos accept --override-channels --channel https://repo.anaconda.com/pkgs/main >/dev/null 2>&1 || true
conda tos accept --override-channels --channel https://repo.anaconda.com/pkgs/r >/dev/null 2>&1 || true

step "Lab 02 — 3/4 Environnement Conda « $ENV_NAME » (environment.yml)"
if conda env list | grep -qE "^$ENV_NAME\s"; then
  conda env update -n "$ENV_NAME" -f environment.yml
else
  conda env create -f environment.yml
fi
conda activate "$ENV_NAME"
python --version
python -m ipykernel install --user --name "$ENV_NAME" --display-name "Python (mlops)"

step "Lab 02 — 4/4 Vérifications demandées"
git --version
conda --version
python --version

# ---------------------------------------------------------------- Lab 03 (Docker, dans le Codespace)
step "Lab 03 — Docker"
if command -v docker >/dev/null && docker info >/dev/null 2>&1; then
  docker version
  docker compose version
  docker run --rm hello-world
else
  echo "Docker n'est pas disponible dans ce Codespace."
  echo "Le dépôt contient .devcontainer/devcontainer.json (Docker-in-Docker) :"
  echo "recrée le Codespace (ou 'Rebuild Container'), puis relance ce script."
fi

# ---------------------------------------------------------------- Notebooks
step "TP 04 et TP 05 — Exécution des notebooks"
jupyter nbconvert --to notebook --execute --inplace \
  --ExecutePreprocessor.kernel_name="$ENV_NAME" --ExecutePreprocessor.timeout=1800 \
  notebooks/04-read-parquet.ipynb
jupyter nbconvert --to notebook --execute --inplace \
  --ExecutePreprocessor.kernel_name="$ENV_NAME" --ExecutePreprocessor.timeout=1800 \
  05-duration-prediction.ipynb

step "Enregistrement sur GitHub"
git add notebooks/04-read-parquet.ipynb 05-duration-prediction.ipynb
if git diff --cached --quiet; then
  echo "Rien de nouveau à enregistrer."
else
  git commit -m "Execute les notebooks 04 et 05 dans Codespaces"
  git push
fi

step "Terminé"
echo "Pour la suite, dans un NOUVEAU terminal :  conda activate $ENV_NAME"
echo "JupyterLab :  jupyter lab --no-browser --ip=0.0.0.0 --port=8888"
