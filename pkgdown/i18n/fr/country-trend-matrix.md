---
title: "Comparer les tendances des indicateurs de santé par pays"
description: "Vérifiez les années manquantes et les années de début et de fin avant de comparer les évolutions."
output: rmarkdown::html_vignette
---

Définissez l’indicateur, la source, la population et les années avant de télécharger. Ce tutoriel utilise deux indicateurs GHO de l’OMS et trois pays du Pacifique occidental. Les chiffres de l’exercice hors ligne sont fictifs.

<!-- chunk:1 -->

Inscrivez un indicateur par ligne dans le plan. `code` indique son identifiant, `first.year` et `last.year` délimitent les années, et `areas` contient les codes pays. Modifiez ces valeurs pour réutiliser le même code.

<!-- chunk:2 -->

## Vérifier chaque combinaison de pays et d’année

Par défaut, l’exercice se déroule hors ligne. Pour un rapport réel, vérifiez la définition des indicateurs et les codes de population, puis exécutez `use.live <- TRUE` après le plan. Exécutez ensuite tous les blocs dans l’ordre. Lors du rendu, `DSIR_RUN_LIVE_TESTS=true` active également les requêtes en ligne.

Le contrôle ci-dessous utilise `wpro_cty` pour vérifier la deuxième dose de vaccin contre la rougeole en 2024 dans les 28 États Membres du Pacifique occidental. Avec `subset(who_areas, who_region == "WPR")`, on obtient 10 autres territoires, soit 38 pays et territoires en tout. Seuls les trois pays de `areas` figurent dans la matrice.

<!-- chunk:3 -->

Les deux modes utilisent la même fonction. `dsir_check_coverage()` donne un statut par pays et par année. Seul l’exercice hors ligne utilise le tableau fictif. Faute d’historique de téléchargement, l’absence d’une ligne reste à vérifier.

<!-- chunk:4 -->

## Choisir les données de la matrice

Lorsque `use.live` est activé, la fonction télécharge chaque indicateur depuis xMart. La description de la population indique la définition attendue. Ajoutez au besoin les codes de sous-groupes publiés dans `dimensions`. Vérifiez la source effective et traitez les requêtes échouées et les sous-groupes ambigus avant d’interpréter les résultats. Tous les tableaux suivants utilisent le même `audit` et indiquent le mode retenu, `Live` ou `Illustrative`. Si le téléchargement échoue, les données fictives ne sont jamais utilisées.

<!-- chunk:5 -->

## Calculer avant d’arrondir

Pour chaque pays, retenez la première et la dernière valeur utilisables de la période. Gardez leurs années exactes, qui peuvent varier selon les pays. Pour une comparaison sur une période identique, exigez les deux années prévues. Les écarts pour ces deux indicateurs de couverture s’expriment en points de pourcentage.

<!-- chunk:6 -->

## Présenter la matrice et sa vérification

Calculez la direction à partir des valeurs non arrondies. Si les deux valeurs affichées sont égales alors que les valeurs d’origine diffèrent, signalez-le dans la cellule. Dans un classeur, gardez la matrice de présentation, la table de vérification des cellules et la vérification annuelle. Conservez aussi les définitions et les critères de requête.

<!-- chunk:7 -->
