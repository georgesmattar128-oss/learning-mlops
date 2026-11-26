# Réponses — « Du modèle au système ML » (`01-intro/cours.md`)

> Les activités B, C et D s'appuient sur des scripts (`01-intro/exemples/diagnostic.py`, entraînement sur des livraisons synthétiques) absents du dépôt du cours. Les réponses ci-dessous décrivent donc la démarche et le résultat attendu. Elles ne s'appuient pas sur une exécution de ces scripts. Les exemples chiffrés viennent du TP 05 (taxis de New York), qui a réellement été exécuté.

## Question de départ

Un excellent score sur des données historiques ne suffit pas pour décider d'utiliser le modèle :

- **Problème de données** : les variables utilisées à l'entraînement ne sont peut-être pas disponibles au moment de la prédiction. Par exemple, la distance réellement parcourue n'est connue qu'à l'arrivée. Les données historiques peuvent aussi ne pas représenter la période future (saison, travaux, nouvelle clientèle).
- **Problème technique** : on ne sait pas comment le modèle sera appelé (API, format d'entrée, délai de réponse), avec quelles versions de bibliothèques il fonctionne, ni comment le recharger de façon fiable.
- **Problème d'usage** : on ignore quelle erreur est acceptable pour le métier (une sous-estimation de 10 min est-elle grave ?), qui utilise la prédiction et ce qui se passe quand elle est fausse.

## Activité A — « `modele_final_v3.joblib`, l'erreur est de 3 »

| # | Question | Preuve associée |
| --- | --- | --- |
| 1 | Quel besoin métier ce modèle sert-il, et 3 est-il meilleur que la référence (une durée moyenne constante) ? | **Besoin** : critère métier et règle de référence |
| 2 | Sur quelles données a-t-il été entraîné : quel fichier, quelle période, quel contenu exact ? | **Données** : schéma, provenance, empreinte SHA-256 du fichier |
| 3 | Avec quel code, quels paramètres, quelle graine et quelles versions de bibliothèques a-t-il été produit ? | **Entraînement** : code, paramètres, versions et journal |
| 4 | « 3 » de quoi : MAE ou RMSE, en minutes, sur l'entraînement ou sur un jeu de validation ? Avec quelle séparation ? | **Évaluation** : séparation documentée et métriques |
| 5 | Ce fichier est-il bien celui qui est utilisé, et a-t-il passé des tests ? | **Livraison** : identifiant d'artefact et tests |

Objectif : passer d'un nom de fichier (« v3 », « final ») à une expérience que n'importe qui peut expliquer et refaire.

## Activité B — Diagnostic de l'environnement

Correspondance avec le schéma du cours, dans GitHub Codespaces :

- **éditeur + terminal** : VS Code dans le navigateur, connecté au Codespace ;
- **conteneur de développement + moteur Docker** : le Codespace lui-même, décrit par `.devcontainer/devcontainer.json`, avec la fonctionnalité *Docker-in-Docker* qui installe un moteur Docker à l'intérieur ;
- **image du laboratoire** : construite à partir du `Dockerfile` (Python 3.12 et dépendances à versions fixées) ;
- **conteneur** : créé par `docker compose run --rm lab …`, puis supprimé après la commande grâce à `--rm` ;
- **scripts et artefacts** : le dépôt monté dans `/workspace`. Les fichiers produits restent donc dans le dépôt après la suppression du conteneur.

**Pourquoi une bibliothèque installée sous Windows n'est pas dans l'image ?** L'image a son propre système de fichiers et son propre interpréteur Python, construits uniquement à partir du `Dockerfile`. Un `pip install` fait sous Windows modifie le Python de Windows, qui est un autre interpréteur sur un autre système. Pour qu'une bibliothèque soit dans le laboratoire, il faut l'ajouter au `Dockerfile` et reconstruire l'image.

## Activité C — Même paramètres deux fois, puis changement de graine

Résultats attendus :

- **Deux exécutions avec les mêmes paramètres et la même graine** : même empreinte des données, mêmes indices d'entraînement et de validation, même MAE. L'expérience est reproductible dans cet environnement.
- **Seule la graine de séparation change** : l'empreinte des données reste identique (les données n'ont pas changé), mais les indices de validation sont différents, et la MAE change un peu.

**Interprétation** : la variation de MAE ne vient pas d'un meilleur modèle. Le modèle est jugé sur un autre échantillon. Choisir la graine qui donne la meilleure MAE reviendrait à « tricher » sur l'évaluation.

Exemple dans le TP 05 : passer de `max_depth=6` à `max_depth=10` sur XGBoost fait gagner 0,06 min de RMSE. Ce gain est du même ordre que ce qu'un autre découpage pourrait produire. Il faut donc le considérer avec prudence.

## Activité D — Recharger le modèle et tester une entrée invalide

- **10 km, 2 arrêts** : les deux valeurs sont dans le domaine d'usage (1 à 30 km, 0 à 5 arrêts). Le pipeline rechargé (`StandardScaler` + `Ridge`) applique la moyenne et l'écart-type appris à l'entraînement, puis les coefficients, et renvoie une durée en minutes.
- **Distance négative** : la demande est refusée par la **validation des entrées**, avant tout appel au modèle. Le contrôle du domaine (distance hors de 1 à 30 km) lève une erreur, et aucune prédiction n'est calculée.

**Différence entre les deux types d'erreur** :

- Une **erreur de validation** est un refus déterministe et explicite : l'entrée ne respecte pas le contrat (type, unité, domaine). Le système dit « je ne peux pas répondre ».
- Une **erreur statistique de prédiction** est l'écart normal entre la durée estimée et la durée réelle, pour une entrée valide. Elle se mesure sur des données (MAE, RMSE) et ne disparaît jamais complètement.

Sans validation, une distance négative produirait un nombre plausible mais faux, sans aucune alerte.

## Restitution individuelle (5 phrases)

1. La référence est un modèle naïf (une durée moyenne constante, `DummyRegressor`) qui sert d'étalon : un modèle candidat n'a d'intérêt que s'il fait nettement mieux qu'elle sur le même jeu de validation.
2. Pour reproduire une expérience, il faut au minimum le fichier de données exact (avec son empreinte SHA-256) et les paramètres d'entraînement avec leurs graines aléatoires, auxquels s'ajoutent le code versionné et les versions des bibliothèques.
3. Une image Docker est un modèle figé (fichiers et instructions), alors qu'un conteneur est une instance de cette image en cours d'exécution, avec son propre processus ; on peut lancer plusieurs conteneurs à partir d'une seule image.
4. Erreur observée dans le TP 05 : avec SciPy 1.18 et scikit-learn 1.9, le `Lasso` refuse la matrice produite par `DictVectorizer` (« Only sparse matrices with 32-bit integer indices are accepted »), ce qui montre qu'un même code peut casser selon les versions des bibliothèques.
5. Une limite empêche la mise en production immédiate : le modèle n'a été évalué que sur un mois de données (mai 2026) avec un seul découpage, sans API, sans validation des entrées ni surveillance de la dérive des données.
