---
title: "Créer une matrice des tendances par pays avec R"
output: rmarkdown::html_vignette
---

Définissez l’indicateur, la source, la population et les années avant de télécharger. Ce tutoriel utilise deux indicateurs GHO de l’OMS et trois pays du Pacifique occidental. Les chiffres de l’exercice hors ligne sont fictifs.

<!-- chunk:1 -->

Inscrivez un indicateur par ligne dans le plan. `code` indique son identifiant, `first.year` et `last.year` délimitent les années, et `areas` contient les codes pays. Modifiez ces valeurs pour réutiliser le même code.

<!-- chunk:2 -->

## Vérifier chaque combinaison de pays et d’année

L’exemple en ligne vérifie la couverture de la deuxième dose de vaccin contre la rougeole en 2024 pour les 28 pays et zones du Pacifique occidental. Pour l’exécuter, utilisez d’abord `Sys.setenv(DSIR_RUN_LIVE_TESTS = "true")`. Vérifiez au préalable la définition et la population de l’indicateur.

<!-- chunk:3 -->

L’exercice hors ligne suit la même méthode. `dsir_check_coverage()` donne un statut par pays et par année. La table d’exercice ne contient pas d’historique de téléchargement. L’absence d’une ligne reste donc à vérifier.

<!-- chunk:4 -->

Pour utiliser les vraies données, appelez `screen_indicator()` sans fournir la table d’exercice. Ajoutez les codes de sous-groupes publiés dans `dimensions` si nécessaire. Traitez les requêtes échouées et les sous-groupes ambigus avant d’interpréter les changements.

<!-- chunk:5 -->

## Calculer avant d’arrondir

Pour chaque pays, retenez la première et la dernière valeur utilisables de la période. Gardez leurs années exactes, qui peuvent varier selon les pays. Pour une comparaison sur une période identique, exigez les deux années prévues. Les écarts pour ces deux indicateurs de couverture s’expriment en points de pourcentage.

<!-- chunk:6 -->

## Présenter la matrice et sa vérification

Calculez la direction à partir des valeurs non arrondies. Si les deux valeurs affichées sont égales alors que les valeurs d’origine diffèrent, signalez-le dans la cellule. Dans un classeur, gardez la matrice de présentation, la table de vérification des cellules et la vérification annuelle. Conservez aussi les définitions et les critères de requête.

<!-- chunk:7 -->
