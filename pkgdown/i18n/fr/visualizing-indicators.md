---
title: "Visualiser les indicateurs de santé et leur incertitude avec R"
description: "Tracez une tendance, comparez les pays ou représentez les intervalles d’incertitude publiés."
output: rmarkdown::html_document
---

<!-- chunk:1 -->

<!-- chunk:2 -->

`gho_clean()`, `sdg_clean()` et `ghe_clean()` renvoient par défaut des tibbles `dsir_data` avec la même structure de base à 15 colonnes. Utilisez `output = "tibble"` pour obtenir un tibble ordinaire. Quelques exemples `ggplot2` couvrent ainsi les graphiques courants : tendances avec bandes d'incertitude, ventilations par sexe ou âge, comparaisons entre pays avec intervalles, graphiques en haltères et suivi des progrès avec `aarr()`.

La méthode expérimentale `plot()` permet de tracer des tendances annuelles et des comparaisons entre pays pour une même année, après vérification des données. Les exemples `ggplot2` ci-dessous permettent d'autres analyses et personnalisations. Le code et les libellés des graphiques sont communs à la version anglaise ; les explications sont traduites ici. Pour l'installation et l'accès aux données, consultez les [premiers pas avec DSIR](DSIR.html).

## Données d'exemple

Les graphiques utilisent la structure nettoyée. Dans une analyse réelle, les données pourraient provenir des API :

<!-- chunk:3 -->

Pour permettre la construction hors ligne et garantir la reproductibilité, nous simulons un petit jeu de données de même structure : un indicateur illustratif de mortalité prématurée due aux maladies non transmissibles (MNT), pour six pays du Pacifique occidental entre 2000 et 2023. `dim1` indique le sexe ; `low` et `high` contiennent les bornes illustratives.

**Toutes les valeurs et tous les graphiques de cette page reposent sur des données simulées, et non sur des estimations publiées par l'OMS.**

<!-- chunk:4 -->

## Graphiques S3 expérimentaux

Les résultats des fonctions de nettoyage conservent les métadonnées d'acquisition et de nettoyage dans les attributs de l'objet. La table simulée ci-dessus ne possède pas d'historique d'acquisition ; la conversion explicite n'en crée pas. Les unités sont définies ici dans le cadre de la simulation.

<!-- chunk:5 -->

<!-- chunk:6 -->

Dans cette comparaison, les Philippines apparaissent en premier, puis la République démocratique populaire lao. Les autres pays suivent dans l’ordre par défaut, selon leur nom. Utilisez `country` pour choisir les pays à afficher et `country_order` pour placer certains pays en haut du graphique.

Après sélection des pays et des années, `plot()` choisit une comparaison pour une année commune ou une tendance. Si plusieurs pays sont suivis dans le temps et que seul le sexe varie dans chaque pays, `facet = "iso3"` compare les sexes dans un panneau par pays. Avec `group = "iso3"`, chaque panneau correspond à un sexe. Utilisez `keep_dimensions = TRUE` lors du téléchargement pour conserver les codes par observation.

Les résultats sont des objets ggplot ordinaires. Les bornes fournies sont représentées par des intervalles, sans supposer de niveau de confiance. Une comparaison utilise une année commune. Les lignes de tendance sont interrompues en cas de valeur manquante ou d'écart supérieur à un an. Aucune méthode n'agrège les données ni ne convertit les unités. Sélectionnez un seul indicateur, une seule série ou mesure et une seule unité, puis filtrez les autres strates ou indiquez les colonnes avec `group` et `facet`. Par exemple, les tendances par sexe peuvent utiliser `group = "dim1"` et `facet = "iso3"`. Si des dimensions variables ont été omises lors du nettoyage, recommencez avec les options de conservation. Après modification de champs nécessaires au graphique marqués `needs_review`, vérifiez les données puis utilisez des correspondances ggplot explicites.

Utilisez `repel = TRUE` pour ajouter des étiquettes de valeur qui s’écartent des étiquettes et des points voisins. Cette option utilise le package facultatif ggrepel. Pour une tendance, `label_last = TRUE` étiquette uniquement la dernière estimation finie de chaque série. Les deux options peuvent être utilisées ensemble.

## Tendances avec une bande d'incertitude

`low` et `high` correspondent directement à `geom_ribbon()`. Filtrez d'abord une seule strate : ici, les deux sexes réunis (`dim1 == "SEX_BTSX"`). `theme_dsi_facet()` est la variante du thème adaptée aux facettes.

<!-- chunk:7 -->

Les intervalles simulés servent à illustrer le graphique. Pour une analyse réelle, vérifiez la définition des intervalles d'incertitude dans la source.

## Ventilations à partir de dim1 / dim2 / dim3

Dans l'ancien GHO, les ventilations par sexe, âge ou autre catégorie figurent dans `dim1`, `dim2` et `dim3`. Associez la strate à `colour` et utilisez une palette accessible aux personnes daltoniennes, comme `scale_color_viridis_d()` de `ggplot2`. Les données simulées reprennent ces dimensions positionnelles ; adaptez les colonnes aux dimensions nommées lorsque vous utilisez xMart.

<!-- chunk:8 -->

## Comparaison entre pays avec intervalles

Pour comparer les pays à un moment donné avec leurs intervalles d'incertitude, sélectionnez la dernière année par pays et utilisez `geom_pointrange()`. Trier l'axe selon la valeur facilite la lecture. Ici, la dernière année est identique pour tous les pays ; vérifiez ce point avec des données réelles.

<!-- chunk:9 -->

## Graphique en haltères pour comparer les progrès

Un graphique en haltères compare deux dates par pays. Construisez une table large à partir de deux sélections filtrées et d'une jointure, sans package supplémentaire de restructuration. Les couleurs proviennent de la palette Okabe–Ito, adaptée aux personnes daltoniennes.

<!-- chunk:10 -->

## Suivre les progrès avec aarr()

`aarr()` calcule le taux annuel moyen de réduction (AARR), une mesure courante du suivi des progrès à l'OMS et à l'UNICEF. Elle s'utilise directement dans `summarise()` avec `.by` sur les données nettoyées. Attention au signe : **une valeur positive indique une baisse de l'indicateur**.

<!-- chunk:11 -->

Une projection simple prolonge la dernière valeur selon l'AARR observé. C'est un outil d'examen rapide, qui ne remplace pas les modèles et hypothèses propres à chaque indicateur utilisés pour les projections officielles à l'horizon 2030.

<!-- chunk:12 -->

## Espacer les étiquettes sur une carte

Ajoutez `repel = TRUE` pour espacer les étiquettes de valeur trop proches. Cette option fonctionne sur les cartes de points et de polygones. Les cartes nécessitent le package sf et l’espacement nécessite le package facultatif ggrepel. Cet exemple en ligne vérifie les données MCV2 de 2024 pour les 28 États Membres du Pacifique occidental. Examinez les pays sans estimation utilisable avant de présenter la carte. Un pays absent ou une valeur manquante ne signifie pas que la couverture est nulle.

<!-- chunk:13 -->

Les points utilisent les coordonnées des centres de la couche ADM0 de l’OMS. Leurs étiquettes indiquent le code du pays ou du territoire et la valeur de couverture lorsqu’elle est disponible. La carte affiche la date de récupération des coordonnées et précise que la version la plus récente du SIG de l’OMS reste à vérifier.

## Vérifier les mises à jour des données cartographiques

Depuis la version 0.21.0, `download = "allow"` active la vérification des données ADM0 de l’OMS au moment du tracé. Pour un cache complet et à jour, le prochain contrôle a lieu au premier tracé après sept jours. Modifiez ce délai avec `update_interval`. Utilisez `auto_refresh = FALSE` pour désactiver ce contrôle, `refresh = TRUE` pour forcer un téléchargement et `download = "never"` pour travailler hors ligne. Les anciens fichiers sans horodatage peuvent nécessiter un nouveau téléchargement.

Consultez le cache hors ligne. Pour vérifier une limite sans la conserver, utilisez `dsir_map_status()`. Pour remplacer le fichier, utilisez directement `dsir_map_update()`. Ces deux fonctions téléchargent les données demandées. Les centres sont conservés séparément des polygones.

<!-- chunk:14 -->

Si la couche a changé, DSIR télécharge les fichiers manquants ou obsolètes pour les pays de la carte et les valide avant de les enregistrer. Si la mise à jour échoue, DSIR affiche un avertissement et utilise le cache précédent s’il couvre toute la carte. Une zone sans données valides provoque une erreur. La date de modification de la couche figure dans `layer_data_edited_at` lorsqu’elle est connue.

## Vérifier toute une région avant le tracé

Choisissez des codes de territoire ou une région de `who_areas`. La région WPR comprend 28 membres et 10 autres territoires. Le téléchargement peut être volumineux. Cet exemple renvoie 76 lignes, avec les limites puis le centre de chaque territoire. Le cache reste inchangé.

<!-- chunk:15 -->

Par défaut, sf vérifie le centre par rapport à l’emprise des limites d’origine en tenant compte de la ligne de changement de date. Vérifiez les points marqués `outside_extent`. Un point `within_extent` peut se trouver entre des îles. Une limite avec des sommets répétés peut fournir une emprise. Si la géométrie est vide, les coordonnées lisibles restent `unverified`. Le dernier appel désactive le contrôle et indique `not_checked`. Le tracé et la mise à jour du cache ne font pas ce contrôle spatial.

La réparation est désactivée par défaut. Si vous avez le droit de modifier vos polygones, essayez `map <- dsir_map(values, boundaries = borders, repair = TRUE)`. Consultez les géométries originales et les deux contrôles dans `dsir_metadata(map)$boundaries$repair`. DSIR refuse les géométries vides ou encore invalides. Les limites ADM0 de l’OMS téléchargées ou en cache restent inchangées.

Pour poursuivre : [WHO xMart et estimations sanitaires mondiales](ghe-xmart.html).
