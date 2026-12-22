---
title: "Votre premier graphique d’indicateurs de santé avec R"
description: "Commencez hors ligne, puis tracez la couverture vaccinale contre la rougeole à partir des données de l’OMS."
output: rmarkdown::html_vignette
---

Commencez par un petit exemple, puis consultez les tableaux pour trouver
la fonction adaptée à votre tâche. Une fonction s’écrit avec des
parenthèses. À l’intérieur, un argument comme `area = "PHL"` sélectionne
les Philippines. Les guillemets indiquent à R que `"PHL"` est du texte.

## Votre premier graphique

1. Dans une nouvelle session R, installez DSIR une seule fois depuis le
   CRAN. Ce graphique nécessite DSIR 1.0.0 ou une version ultérieure.
   Lancez `library(DSIR)` à chaque démarrage de R et vérifiez la version
   installée avant de continuer.

<!-- chunk:1 -->

2. Copiez tout le bloc suivant dans la console. Les chiffres sont fictifs.
   Après l’installation, vous pouvez faire cet exercice sans connexion.
   La flèche `<-` enregistre le résultat sous le nom indiqué à gauche.

<!-- chunk:2 -->

Le tableau contient une ligne par année. `summary()` indique les années
disponibles et les valeurs manquantes. Dans RStudio, le graphique s’affiche
dans l’onglet Plots.

3. Enregistrez le graphique en PNG. `getwd()` indique le dossier où R a
enregistré le fichier.

<!-- chunk:3 -->

4. Essayez ensuite avec des données réelles. Cette étape utilise Internet.
   `MCV2` est le code GHO de la couverture de la deuxième dose de vaccin
   contre la rougeole. `area` sélectionne les pays et `year_from` et
   `year_to` définissent les années à télécharger. Cet exemple utilise xMart
   pour les Philippines. Vérifiez que chacune des trois années a une seule
   estimation utilisable. Si le code s’arrête, consultez le motif dans
   `coverage`. Citez les données avec `dsir_citation()`.

<!-- chunk:4 -->

Tapez `?gho_data` dans la console pour ouvrir l’aide complète. Si R ne
trouve pas une fonction DSIR, lancez `library(DSIR)` et vérifiez la
version avec `packageVersion("DSIR")`. Pour préparer un rapport, consultez le
[tutoriel sur la matrice des tendances par pays](country-trend-matrix.html).

## Rechercher et télécharger les données GHO de l’OMS

GHO désigne l’Observatoire mondial de la santé de l’OMS. Cherchez d’abord
le code de l’indicateur, puis choisissez les pays, les années et les
sous-groupes souhaités. Le premier téléchargement exige une connexion.
Voir aussi [le mode hors ligne et la reprise des lots](data-snapshots.html#offline-gho).

Les exemples GHO et ODD avec `year` nécessitent DSIR 1.1.2 ou une version ultérieure.
Pour [choisir des années précises](DSIR.html#select-years), utilisez
`year = 2024` ou `year = c(2015, 2020, 2024)`. Pour une période
incluant les deux bornes, indiquez `year_from` et `year_to` sans `year`.

| Fonction | À quoi elle sert et comment l’utiliser |
| --- | --- |
| `gho_indicators()` | Cherche des indicateurs par mot-clé. Essayez `gho_indicators(search = "measles")` et relevez le code de l’indicateur. Utilisez `gho_indicators("SDGSUICIDE", backend = "both")` pour consulter les deux répertoires. Un code partagé apparaît pour chaque source, xMart en premier. Pour télécharger les données, utilisez la source de la ligne choisie. |
| `gho_info()` | Comparez les deux sources pour un code exact. Précisez `area` ou `year` pour connaître la couverture. Avec `details = TRUE`, téléchargez les observations et vérifiez les années utilisables. |
| `gho_download()` | Passez des codes ou une table avec `indicator_code`. Le paramètre `year` vaut pour tout le lot. Vérifiez `batch$status` avant d’utiliser `batch$data`. Relancez les échecs avec `gho_download(batch)`. Pour reprendre après un redémarrage, choisissez un dossier `checkpoint` au départ puis répétez la requête avec `resume = TRUE`. |
| `gho_dimensions()` | Liste les valeurs d’une dimension. Essayez `gho_dimensions("MCV2", dimension = "SpatialDimType")`. |
| `gho_data()` | Téléchargez un indicateur en précisant `area` et `year`. Utilisez `clean = FALSE` pour les champs d’origine. Fixez la source et utilisez `cache = "prefer"` pour réutiliser les observations ou `"only"` pour les relire hors ligne. Pour l’incidence de la tuberculose, le MCV2 et le DTP3, comparez les données avec `check_freshness = TRUE` ou consultez les [publications officielles](ghe-xmart.html) directement avec `backend = "release"` et `release`. |
| `gho_clean()` | Met une table GHO existante au format DSIR. Utilisez `gho_clean(raw, keep_dimensions = TRUE, keep_metadata = TRUE)` pour garder les détails. |
| `gho_has_data()` | Vérifie si la sélection contient des observations. Essayez `gho_has_data("MCV2", area = "PHL", year = 2024)`. Une requête échouée renvoie `NA`. |
| `gho_count()` | Compte les observations. Essayez `gho_count("MCV2", area = "PHL", year = 2024)`. Plusieurs sous-groupes peuvent être comptés pour une même année. |
| `gho_coverage()` | Indique la période, le nombre d’années distinctes et le nombre d’observations par zone. Un téléchargement incomplet ne produit aucun résumé. Essayez `gho_coverage("MCV2", area = c("PHL", "LAO"), year = 2020:2024)`. |
| `gho_last_updated()` | Consulte la date de mise à jour indiquée par la source. Essayez `gho_last_updated("MCV2", diagnostics = TRUE)` pour voir aussi le statut de la requête. |

## Rechercher les estimations de mortalité et de morbidité de l’OMS

GHE désigne les estimations sanitaires mondiales de l’OMS. Avant de
comparer, précisez la cause, la mesure, le sexe, l’âge, l’année et le pays.

| Fonction | À quoi elle sert et comment l’utiliser |
| --- | --- |
| `ghe_causes()` | Cherche des causes. Essayez `ghe_causes(search = "diabetes")` et relevez le code de la cause. |
| `ghe_dimensions()` | Liste les choix d’une dimension. Essayez `ghe_dimensions("measure")` pour voir les mesures disponibles. |
| `ghe_data()` | Télécharge la table GHE. Utilisez `clean = TRUE` pour une table DSIR et ajoutez `keep_dimensions = TRUE` pour conserver les unités et la population. Essayez `ghe_data("PHL", year = 2021, sex = "TOTAL", age = "TOTAL", cause = 0, measure = "deaths")`. Le code 0 désigne toutes les causes. |
| `ghe_download()` | Depuis DSIR 1.1.2, suivez un [lot par cause](DSIR.html#batch-downloads). Passez les codes des causes en premier argument. Vérifiez `batch$status` et relancez les échecs avec `ghe_download(batch)`. Évitez de cumuler les totaux et leurs composantes. |
| `ghe_coverage()` | Indique les années disponibles pour la cause et la population choisies. Essayez `ghe_coverage("PHL", sex = "TOTAL", age = "TOTAL", cause = 0)`. |
| `ghe_clean()` | Met les estimations au format DSIR. Utilisez `ghe_clean(estimates, keep_dimensions = TRUE)` pour garder le sexe, l’âge et l’unité, entre autres. |

## Rechercher et télécharger les données des ODD

Les ODD sont les objectifs de développement durable des Nations Unies.
Un indicateur peut regrouper plusieurs séries. Le code `series` précise
quelles observations télécharger.

| Fonction | À quoi elle sert et comment l’utiliser |
| --- | --- |
| `sdg_goals()` | Liste les objectifs. Ajoutez `include_children = TRUE` pour voir leurs cibles. |
| `sdg_targets()` | Liste les cibles. Ajoutez `include_children = TRUE` pour voir leurs indicateurs. |
| `sdg_indicators()` | Cherche des indicateurs. Essayez `sdg_indicators(search = "mortality")`. |
| `sdg_areas()` | Liste les codes géographiques reconnus par l’ONU. Appelez la fonction sans argument. |
| `sdg_dimensions()` | Donne les codes et libellés des dimensions. Avec `sdg_dimensions("3.6.1", include_attributes = TRUE)`, vous voyez aussi les codes des attributs. |
| `sdg_coverage()` | Affiche les années et les nombres d’observations par zone et série. Essayez `sdg_coverage("3.6.1", area = "PHL", year = c(2015, 2020))` pour choisir une série. |
| `sdg_data()` | Télécharge les observations. Essayez `sdg_data("3.6.1", area = "PHL", series = "SH_STA_TRAF", year = 2020)` pour le taux de mortalité routière. Utilisez un seul type de code géographique par requête, ISO3 ou M49. |
| `sdg_download()` | Depuis DSIR 1.1.2, suivez un [lot par indicateur](DSIR.html#batch-downloads). Vérifiez `batch$status` et repérez les séries communes dans `batch$items`. Relancez les échecs avec `sdg_download(batch)`. |
| `sdg_clean()` | Met une table ODD brute au format DSIR. Utilisez `keep_dimensions = TRUE` et `keep_metadata = TRUE` pour conserver les sous-groupes et les attributs. |
| `sdg_last_updated()` | Consulte la date de mise à jour de la base entière. Appelez la fonction sans argument. Une série peut avoir son propre calendrier de mise à jour. |

## Vérifier et organiser les données

| Fonction | À quoi elle sert et comment l’utiliser |
| --- | --- |
| `as_dsir_data()` | Convertit une table déjà conforme au format DSIR. Vérifiez les noms et les types des colonnes, puis essayez `as_dsir_data(table)`. |
| `bind_indicators()` | Empile les lignes de plusieurs tables nettoyées. Essayez `bind_indicators(a, b)`. Vérifiez l’indicateur et l’unité avant toute comparaison. |
| `dsir_metadata()` | Affiche la source, les critères de requête et le nettoyage enregistrés. Après le téléchargement, essayez `dsir_metadata(mcv2)$sources`. |
| `dsir_citation()` | Citez hors ligne une extraction documentée, un instantané ou un lot. Utilisez `dsir_citation(batch, format = "table")` pour produire la table des sources. Vérifiez les champs manquants et citez le logiciel séparément avec `citation("DSIR")`. |
| `dsir_check_coverage()` | Vérifie chaque combinaison de pays et d’année. Essayez `dsir_check_coverage(mcv2, "PHL", 2022:2024)`. Le résultat distingue la valeur utilisable, la valeur manquante, l’absence d’observation, l’échec de requête et les cas à vérifier. |
| `dsir_profile()` | Repérez les réponses utilisables et les années avec plusieurs lignes par territoire. Consultez `who_areas` pour inclure les autres territoires. Une année commune ne garantit pas la comparabilité. |
| `print()` | Affiche un aperçu de la table et de son contexte. Essayez `print(clean)` ou tapez le nom de la table. |
| `summary()` | Résume la couverture, les sous-groupes et les valeurs manquantes. Essayez `summary(clean)`. |
| `iso3_to_m49()` | Convertit un code pays à trois lettres en code M49 de l’ONU. Essayez `iso3_to_m49("PHL")`. |
| `m49_to_iso3()` | Convertit un code M49 en code pays à trois lettres. Essayez `m49_to_iso3("608")`. |
| `iso3_to_region()` | Donne la région OMS à partir d’un code ISO3 sans distinction de casse. Essayez `iso3_to_region("phl", long = TRUE)` pour le nom complet. |

Plusieurs tables sont disponibles hors ligne. `who_countries` donne
les noms et codes des pays. `wpro_cty`, `afro_cty`, `amro_cty`, `emro_cty`,
`euro_cty`, `searo_cty` et `pic_cty` facilitent les sélections régionales.
`gho_catalog`, `ghe_catalog` et `sdg_catalog` sont des répertoires datés.
`who_std_pop` fournit les poids pour la standardisation selon l’âge.

## Calculer des mesures de santé

| Fonction | À quoi elle sert et comment l’utiliser |
| --- | --- |
| `aarr()` | Estime le taux annuel moyen de réduction. Essayez `100 * aarr(2019:2023, c(100, 94, 93, 87, 85), ci = TRUE)` pour la tendance et ses limites de confiance à 95 % en pourcentage. Fournissez une valeur par année. |
| `age_standardize()` | Calcule un taux standardisé directement. Donnez les événements `count`, la population `pop` et les poids `stdpop` dans le même ordre d’âge. `per` fixe l’échelle et `ci = TRUE` ajoute un intervalle. |
| `life_table()` | Construit une table de mortalité du moment à partir des âges de début `age` et des taux de mortalité `mx` par personne-année. Précisez `sex` si besoin. La colonne `ex` donne l’espérance de vie restante. |
| `geomean()` | Calcule une moyenne géométrique. Essayez `geomean(c(0.6, 0.8, 0.95))`. Utilisez `w` pour pondérer les valeurs. |

## Projeter une tendance et évaluer une cible

DSIR 1.1.0 a introduit les six fonctions de base. La version 1.1.1 ajoute
`dsir_preflight()`, `dsir_sensitivity()` et les options de présentation
ci-dessous. Suivez le [tutoriel de projection](projections.html) pour
installer la version 1.1.2 depuis GitHub, examiner la révision de taux de
mortalité fictifs et comparer deux périodes pour la couverture vaccinale.

| Fonction | À quoi elle sert et comment l’utiliser |
| --- | --- |
| `dsir_preflight()` | Vérifiez les années, les bornes et les valeurs de référence avant l’ajustement. Consultez `issues` pour repérer les problèmes qui bloquent le calcul. |
| `dsir_trend()` | Estimez la tendance passée de chaque série. Précisez les groupes avec `by` et consultez `diagnostics` avant la projection. |
| `dsir_project()` | Prolongez une tendance selon un scénario sur l’échelle initiale, logarithmique ou logit. La projection ne fournit aucun intervalle de prévision. |
| `dsir_target()` | Définissez une cible ou choisissez `dsir_target("3.2.1")` pour la mortalité des moins de cinq ans à l’échelle nationale en 2030. |
| `dsir_assess()` | Comparez au seuil la valeur actuelle et celle de l’année cible. Vérifiez les arrondis avec `digits`. Utilisez `summary(x, compact = TRUE)` pour compter les groupes qui risquent de ne plus atteindre la cible. |
| `required_aarr()` | Calculez la baisse annuelle minimale requise pour atteindre un plafond positif. Multipliez `required_aarr(30, 25, 6)` par 100 pour obtenir un pourcentage. |
| `dsir_compare()` | Distinguez l’effet des révisions de celui des années ajoutées. Comparez les trois évaluations avec `x$table` et `plot(x, type = "revision")`. |
| `dsir_sensitivity()` | Comparez les scénarios nommés au premier scénario. Comptez les changements de décision parmi les séries appariées et signalez séparément les séries qui deviennent évaluables ou cessent de l’être. |

## Créer des graphiques, des cartes et des tableaux

| Fonction | À quoi elle sert et comment l’utiliser |
| --- | --- |
| `plot()` | Trace des observations DSIR. Choisissez `type = "trend"` pour une évolution ou `type = "compare", year = 2024` pour une même année. Dans une comparaison qui inclut la Chine et les Philippines, `country_order = c("CHN", "PHL")` les place en haut du graphique. Utilisez `repel = TRUE` pour espacer les étiquettes et `label_last = TRUE` pour les limiter au dernier point de chaque série. |
| `dsir_map()` | Cartographiez une estimation par pays pour une même année avec sf. Essayez `dsir_map(mcv2, year = 2024, type = "point", download = "allow")`. Les mises à jour sont vérifiées tous les sept jours lors du tracé. Utilisez `auto_refresh = FALSE` pour désactiver ce contrôle ou `download = "never"` pour travailler hors ligne. Voir l’[exemple](visualizing-indicators.html). La réparation est désactivée par défaut. Réservez `repair = TRUE` aux polygones fournis que vous avez le droit de modifier. |
| `dsir_map_cache()` | Consultez les fichiers locaux hors ligne. Utilisez `dsir_map_cache("PHL")` pour les limites et le centre des Philippines. Un fichier valide peut être obsolète. |
| `dsir_map_status()` | Vérifiez une limite avec `dsir_map_status("PHL")` ou une région avec `dsir_map_status(region = "WPR", type = "both")`. Le contrôle des centres télécharge les limites détaillées par défaut. Utilisez `type = "point", spatial = FALSE` pour les coordonnées seules. Le cache reste inchangé. |
| `dsir_map_update()` | Téléchargez uniquement les fichiers choisis sans tracer de carte. Essayez `dsir_map_update(c("PHL", "LAO"), type = "point")`. Vérifiez chaque résultat. En cas d’échec, le fichier précédent est conservé. |
| `theme_dsi()` | Applique le style DSIR à un graphique ggplot. Ajoutez `+ theme_dsi(base_size = 12)`. |
| `theme_dsi_facet()` | Applique le style aux graphiques composés de panneaux. Ajoutez `+ theme_dsi_facet()` et utilisez `base_size` pour régler le texte. |
| `ggpie()` | Crée un diagramme circulaire. Les scripts existants peuvent continuer à utiliser `DSIR::ggpie(table, "category", "value")`. Utilisez `.label = FALSE` pour masquer les étiquettes. Pour un nouveau projet, essayez `ggforma::ggpie(table, "category", "value")` du package [ggforma](https://github.com/shanlong-who/ggforma). |
| `scale_x_dsi_col()` | Aligne les barres horizontales sur l’axe lorsque x est numérique. Ajoutez `+ scale_x_dsi_col()`. |
| `scale_y_dsi_col()` | Aligne les colonnes verticales sur l’axe lorsque y est numérique. Ajoutez `+ scale_y_dsi_col()`. |
| `dsi_flextable_defaults()` | Définit le style DSIR pour les nouveaux tableaux flextable de la session. Lancez `dsi_flextable_defaults(font_size = 11)` avant de créer le tableau. |

DSIR maintient sa fonction de diagramme circulaire pour préserver la compatibilité et corriger les erreurs. Les thèmes `theme_dsi()` et `theme_dsi_facet()` continuent d’être maintenus.

## Sauvegarder les données et vérifier les mises à jour

| Fonction | À quoi elle sert et comment l’utiliser |
| --- | --- |
| `snapshot()` | Enregistre une expression dans un fichier RDS local. Utilisez `refresh = TRUE` pour la réévaluer. Passez le lot GHO entier pour préserver le fichier en cas d’échec. `batch$data` seul perd les informations sur le lot. |
| `data_snapshot()` | Enregistre un extrait avec les critères de la requête. Utilisez `data_snapshot(raw, file = "old.rds")` avec les données brutes GHO ou ODD, ou le résultat de `ghe_data()`. |
| `compare_snapshots()` | Compare des extraits de même source et de même sélection. Utilisez `compare_snapshots("old.rds", "new.rds")` pour voir les ajouts, retraits et révisions. |

## Comment avez-vous utilisé DSIR ?

[Partagez votre expérience](https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml) à partir d’un exemple public. Le partage est facultatif. Votre ticket GitHub et votre nom d’utilisateur sont publics. Nous demandons un accord distinct pour répertorier un cas.
