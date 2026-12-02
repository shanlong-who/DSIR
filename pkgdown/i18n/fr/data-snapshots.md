---
title: "Enregistrer et comparer des instantanés vérifiables"
output: rmarkdown::html_vignette
---

`data_snapshot()` enregistre un extrait et les critères de sa requête. `compare_snapshots()` compare deux extractions hors ligne. Chaque instantané contient un indicateur GHO ou ODD, ou une cause GHE, provenant d’une même source. `snapshot()` sert à mettre le résultat d’une expression R en cache.

<!-- chunk:1 -->

## Partir d’une sélection complète

Téléchargez un indicateur pour des pays et des années précis. Répétez ensuite la même requête auprès de la même source. Pour GHO et ODD, utilisez `clean = FALSE` pour conserver les colonnes d’origine. Attribuez un nom de fichier différent à chaque instantané.

<!-- chunk:2 -->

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
