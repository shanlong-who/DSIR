---
title: "Mettre en cache, reprendre et comparer les extractions de données"
description: "Reprenez un téléchargement du GHO, citez la source et comparez deux extractions enregistrées."
output: rmarkdown::html_vignette
---

`data_snapshot()` enregistre un extrait et les critères de sa requête. `compare_snapshots()` compare deux extractions hors ligne. Chaque instantané contient un indicateur GHO ou ODD, ou une cause GHE, provenant d’une même source. `snapshot()` sert à mettre le résultat d’une expression R en cache.

<!-- chunk:1 -->

## Partir d’une sélection complète

Cette étape nécessite une connexion Internet. Pour travailler hors ligne, passez à la section suivante.

Téléchargez un indicateur pour des pays et des années précis. Répétez ensuite la même requête auprès de la même source. Pour GHO et ODD, utilisez `clean = FALSE` pour conserver les colonnes d’origine. Attribuez un nom de fichier différent à chaque instantané.

<!-- chunk:2 -->

Pour une [publication officielle](ghe-xmart.html), conservez le relevé d’origine du téléchargement. Deux éditions de la même série du programme sont comparables si la sélection et les clés concordent. Vérifiez `old_release` et `new_release` dans `result$summary`. Même si vous avez demandé la dernière édition, `dsir_citation()` cite l’édition et le fichier obtenus.

## Faire l’exercice hors ligne

Créez d’abord des données fictives et enregistrez-les. Le code précise la source et la sélection.

<!-- chunk:3 -->

Simulez ensuite une nouvelle extraction. L’exemple contient des ajouts, des retraits, des révisions de valeur et des changements de note.

<!-- chunk:4 -->

L’instantané est un fichier RDS local. Ouvrez-le avec `readRDS()` pour examiner les données brutes, la clé et la sélection.

<!-- chunk:5 -->

## Repérer les extraits comparables

Utilisez la même source, la même sélection et la même clé dans les deux instantanés. La clé est l’ensemble de champs qui identifie une observation, par exemple la zone, l’année, le sexe et l’âge. Une clé incomplète ou en double produit une erreur. Vérifiez aussi les unités. Si vous avez filtré la table vous-même, décrivez toute la sélection dans `scope`.

## Comprendre les valeurs, les notes et la précision

Le résultat distingue une révision de valeur d’un changement limité aux notes ou à d’autres métadonnées. `fields` permet de choisir les champs comparés. `tolerance` indique l’écart numérique absolu accepté. Les valeurs d’origine gardent leur précision.

<!-- chunk:6 -->

## Sauvegarder des extraits GHE et ODD

Pour GHE, utilisez directement le résultat de `ghe_data()`. La clé comprend la cause, la mesure, le sexe et l’âge. Pour les ODD, utilisez les observations brutes. La clé comprend la série, la zone, la période et les ventilations publiées. Un extrait vide dépourvu de colonnes d’observation ne permet pas d’établir une clé.

<!-- chunk:7 -->

La date de téléchargement, la date de création de l’instantané, l’année observée et la date de mise à jour de la source ont des rôles distincts. La comparaison montre les différences constatées. Consultez la source pour connaître la date précise ou la raison d’une révision.

## Relire les observations GHO hors ligne {#offline-gho}

Vous devez préparer un rapport sur la vaccination pendant un déplacement. Avant de partir, téléchargez la couverture de la deuxième dose de vaccin contre la rougeole aux Philippines, en RDP lao et au Viet Nam de 2022 à 2024. Précisez la source. Le code suivant est à exécuter manuellement. Il ne s’exécute pas à la construction du package.

<!-- chunk:8 -->

Même après un téléchargement complet, il peut manquer une année pour un pays. Ouvrez une nouvelle session R et relisez les données hors ligne pour vérifier les neuf couples pays-année attendus. Le cache conserve les observations avant nettoyage. Vous pouvez donc demander les dimensions et les métadonnées lors de la relecture.

<!-- chunk:9 -->

| `cache` | Utilisation |
| --- | --- |
| `"off"` | Requête en ligne par défaut, sans enregistrer les observations GHO sur disque. |
| `"refresh"` | Tenter une mise à jour immédiate de la copie locale. |
| `"prefer"` | Utiliser le cache pendant `max_age` jours (7 par défaut), puis tenter une mise à jour. |
| `"only"` | Travailler hors ligne. Choisissez `"xmart"`, `"legacy"` ou `"release"` comme source. Pour une publication officielle, reprenez la même valeur de `release`. En l’absence de copie utilisable, DSIR renvoie un avertissement et un état d’échec. |

Le dossier par défaut est `file.path(tools::R_user_dir("DSIR", "cache"), "gho", "v1")`. Utilisez `cache_dir` pour choisir un autre dossier local de confiance. Séparez-le des fichiers de reprise, des instantanés et des projets partagés.
Dans le dossier par défaut, chaque source dispose de 256 Mio, copie précédente de chaque entrée comprise. Si une écriture dépasse cette limite, DSIR renvoie les données téléchargées avec un avertissement et conserve les entrées existantes. Pour les volumes plus importants, choisissez un autre dossier local.

Conservez l’indicateur, la source, les zones, les années, les ventilations et le répertoire du cache. L’ordre des codes de pays peut changer. Une sélection plus restreinte nécessite son propre téléchargement. La sélection automatique de la source peut demander une connexion même si le cache existe. La relecture hors ligne conserve la date du contrôle antérieur sans vérifier la publication actuelle. Un nouveau contrôle avec `cache = "only"` renvoie `unverified`. Le contrôle antérieur, le cas échéant, figure sous `freshness$previous`.

### Quand accepter une copie plus ancienne

Par défaut, DSIR signale l’échec de l’actualisation. Avec `on_failure = "cache"`, vous pouvez reprendre une copie de la même requête et de la même source après une panne temporaire ou lire une copie périmée hors ligne. Le délai `max_stale = 30` court à partir du **téléchargement initial**. Pour une durée normale de 7 jours et une limite de secours de 30 jours, un dépassement du délai de réponse au dixième jour permet de relire la copie. Au jour 31, elle est refusée. La lecture ne prolonge aucun délai.

Consultez séparément `delivery$mode` et `refresh$status`. Avec `fallback`, vous pouvez obtenir un extrait complet alors que la mise à jour a échoué. Une réponse vide valide reste vide. DSIR rejette les écarts de décompte ou d’identité de l’indicateur. Il ne comble pas les années manquantes à partir d’une autre source.

### Reprendre un lot après un redémarrage

Réservez un nouveau dossier local à chaque lot. Les fichiers de reprise restent indépendants du cache. Enregistrez le script suivant. Au premier lancement, gardez `restart <- FALSE`. Après une interruption, remplacez cette valeur par `TRUE` et relancez le script dans une autre session.

<!-- chunk:10 -->

Conservez la liste et l’ordre des codes, les filtres et les paramètres du cache. Les indicateurs terminés peuvent être réutilisés. Un indicateur interrompu est repris à la première page pour éviter de mélanger des révisions. Avant de réunir les observations, examinez la progression, les résultats des mises à jour et les dates de téléchargement. Si le lot est encore en mémoire, utilisez `gho_download(batch)` pour réessayer. Cette relance ne modifie pas le dossier de reprise. Si l’enregistrement échoue en cours de route, consultez `batch$checkpoint$durable` et `batch$checkpoint$saved_codes` avant de reprendre depuis le disque.

Passez le lot entier à `snapshot()` pour actualiser un fichier. En cas d’échec, de lot incomplet ou de recours à une copie de secours, le fichier précédent reste intact et les diagnostics courants sont renvoyés. Une réponse vide confirmée peut remplacer les anciennes observations. La table `batch$data` seule ne permet pas de retrouver les requêtes échouées. Conservez séparément chaque extrait retenu pour le rapport avec `data_snapshot()`.

### Citer les données et le logiciel

<!-- chunk:11 -->

La citation conserve la date du téléchargement initial, même hors ligne. Les requêtes échouées sont omises avec un avertissement. Examinez `status` et `missing_fields` et distinguez la requête initiale des sélections ultérieures. Indiquez séparément la publication ayant servi au contrôle. Citez le logiciel avec `citation("DSIR")`.
