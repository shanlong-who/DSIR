---
title: "Projeter des indicateurs de santé et évaluer des cibles"
description: "Évaluer la mortalité des enfants, comparer deux éditions sur les mêmes années et définir une cible de couverture."
output: rmarkdown::html_document
---

Un pays a déjà atteint une cible de mortalité. Si la tendance se poursuit, respectera-t-il encore le seuil à l’échéance ? Étudiez deux pays fictifs, puis refaites les calculs après une révision des données. Enfin, utilisez les données de vaccination de trois pays du Pacifique occidental.

## Installer DSIR 1.1.0 depuis GitHub

Les six fonctions nécessitent **DSIR 1.1.0 ou une version ultérieure**. La version 1.0.0 du CRAN ne les propose pas. Installez le package une fois en ligne dans une nouvelle session R. Les exemples fonctionnent ensuite hors ligne.

<!-- chunk:1 -->

<!-- chunk:2 -->

## Choisir une série et un seuil

La [cible 3.2 des ODD](https://sdgs.un.org/goals/goal3) fixe des seuils nationaux pour 2030. La mortalité des moins de cinq ans (indicateur 3.2.1) doit descendre à 25 décès pour 1 000 naissances vivantes ou moins. Pour la mortalité néonatale (3.2.2), le plafond est de 12. Vérifiez le groupe d’âge et le dénominateur. Les deux définitions sont disponibles hors ligne. Pour consulter le répertoire des cibles de l’ONU, utilisez `sdg_targets()`.

<!-- chunk:3 -->

Avec vos propres données, vérifiez d’abord l’indicateur, l’unité, l’édition, le territoire et la population. Sur une table nettoyée par DSIR, vous pouvez regrouper les observations par `iso3` et par strate. Si votre table utilise d’autres noms de colonnes pour l’année et la valeur, précisez-les. Gardez une seule valeur par groupe et par année. Si vous définissez le début de la tendance avec `start`, conservez les années antérieures nécessaires au calcul de la référence.

## Estimer la tendance et la prolonger

L’exemple utilise les deux extrémités de la période pour faciliter la vérification à la main. Six ans séparent 2018 et 2024. Passer de 40 à 30 correspond à une baisse annuelle de 4,68 % environ. La pente sur l’échelle logarithmique est négative et le taux annuel moyen de réduction (AARR) est positif. Par défaut, la régression utilise toutes les années disponibles. Son intervalle de confiance décrit uniquement l’incertitude sur la tendance passée.

<!-- chunk:4 -->

Le signal `gaps` indique des années manquantes entre les observations. DSIR conserve ces lacunes.

Dans le pays A, la baisse nécessaire est d’environ 2,99 % par an. Au rythme observé, la projection pour 2030 donne 30 × (30 / 40) = 22,5. A est en bonne voie (`on_track`). Le pays B est déjà sous le seuil de 25. Si la hausse persiste, il repassera au-dessus en 2030 (`at_risk`). Utilisez les valeurs avant arrondi pour décider. Ces catégories décrivent le scénario choisi. Elles ne constituent pas une évaluation officielle et ne donnent aucune probabilité d’atteindre la cible.

<!-- chunk:5 -->

Si vous maintenez la dernière valeur en cas de dégradation, B reste à 22. Comparez ces deux hypothèses avant d’en retenir une pour votre rapport. Pour simuler une baisse annuelle de 3 %, utilisez `rate = log(0.97)` sur l’échelle logarithmique. Pour maintenir chaque série à sa dernière valeur, passez la table initiale avec `method = "constant"`.

<!-- chunk:6 -->

## Reprendre les mêmes années avant de prolonger la période

La nouvelle édition fait passer l’estimation du pays A pour 2024 de 30 à 32 et ajoute 2025 pour les deux pays. Gardez la même définition, les mêmes unités, les mêmes groupes, la même méthode et la même cible. Notez la source et la date de disponibilité de chaque édition. La dernière année estimée peut précéder la publication.

<!-- chunk:7 -->

Pour le pays A, lisez les trois calculs dans l’ordre.

| Calcul | Édition | Période | Projection pour 2030 |
| --- | --- | --- | ---: |
| A | Première | 2018–2024 | 22,5 |
| B | Deuxième | 2018–2024 | 25,6 |
| C | Deuxième | 2018–2025 | Environ 24,4 |

La comparaison entre le premier et le dernier calcul masque deux changements de sens opposé. Après révision des estimations, la projection passe au-dessus de 25. Avec une année de plus, elle redescend sous le seuil. Cette comparaison ne permet pas d’attribuer la révision à une enquête, une méthode ou un événement précis. Les [instantanés](data-snapshots.html) conservent la trace des observations utilisées.

## Choisir une échelle pour la couverture

Pour des pourcentages strictement compris entre 0 et 100, indiquez les deux bornes avec `scale = "logit"`. Cette tendance ne peut pas utiliser directement les valeurs égales à 0 ou à 100. Consultez les diagnostics et examinez ces observations avant de décider comment les traiter. Pour une évolution annuelle dans l’unité d’origine, comme les années d’espérance de vie, envisagez `scale = "identity"`.

<!-- chunk:8 -->

À partir de 80 %, une hausse relative de 10 % donne un seuil de 88 %. Une hausse de 10 points de pourcentage donne 90 %. Le constat à la date actuelle change selon le seuil. Ces cibles locales servent d’illustration. Par défaut, elles reprennent la valeur initiale de l’édition fournie. Si le programme fixe la référence à 80 %, indiquez `baseline = "fixed"` et `baseline_value = 80` dans la définition de la cible.

## Utiliser des données vaccinales du Pacifique occidental

Les 33 pourcentages ci-dessous indiquent la couverture nationale de la troisième dose du vaccin contre la diphtérie, le tétanos et la coqueluche (DTC3) en RDP lao, aux Philippines et au Viet Nam. Ils proviennent des [estimations de la couverture vaccinale nationale de l’OMS et de l’UNICEF](https://data.unicef.org/resources/dataset/immunization/), révision 2025, série `IM_DTP3`, consultées le 21 décembre 2026 via UNICEF Data Warehouse ([CC BY 3.0 IGO](https://creativecommons.org/licenses/by/3.0/igo/)). Le seuil de 90 % sert d’illustration. Les projections sont nos propres calculs.

<!-- chunk:9 -->

<!-- chunk:10 -->

Pour la RDP lao, les deux scénarios partent de 67 % en 2025. La régression depuis 2015 donne environ 58 % en 2030. Depuis 2020, elle donne environ 72 %. La pente change de signe. Les deux résultats restent sous le seuil de 90 %. Présentez aussi la sensibilité de la projection au choix de la période.

## Consigner les hypothèses

Précisez la source et l’édition, la période, l’échelle, le point de départ de la projection, le traitement des tendances défavorables, la définition de la cible, la portée géographique et les groupes impossibles à évaluer. Consultez `results`, `diagnostics` et `metadata` avant de diffuser un graphique. Les nouvelles estimations peuvent changer les conclusions même si la cible reste identique.
