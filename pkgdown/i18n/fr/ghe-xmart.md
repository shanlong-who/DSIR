---
title: "Télécharger les estimations sanitaires mondiales de l’OMS avec R"
description: "Sélectionnez une cause de décès, une tranche d’âge, le sexe et une mesure. Vérifiez les estimations disponibles."
output: rmarkdown::html_document
---

<!-- chunk:1 -->

Pour les estimations de mortalité, commencez par **Explorer les choix disponibles dans les GHE**. Choisissez la cause et la population, puis vérifiez les données disponibles avant de comparer les nombres de décès et les taux de mortalité. Les deux premières sections expliquent comment choisir la source des indicateurs du GHO.

## Choisir une source pour le GHO

Précisez `backend = "xmart"` ou `backend = "legacy"` pour retrouver le même service. Les deux peuvent réviser les estimations historiques. La date de traitement dans xMart ou l’horodatage de legacy ne permettent pas d’identifier l’édition reçue. Les estimations sanitaires mondiales (GHE) utilisent toujours xMart. Les exemples nécessitant le réseau sont affichés sans exécution lors de la construction du tutoriel.

Pour les estimations nationales annuelles, le mode par défaut `backend = "auto"` sélectionne legacy pour les six indicateurs ci-dessous. Utilisez `spatial_type = "country"` ou fournissez des codes pays ISO3. Tous les territoires indiqués doivent figurer dans `who_countries` et aucun filtre de dimension ne doit être appliqué. Cette règle pour le service public découle des comparaisons du 19 décembre 2026. Le message de sélection en indique la raison. Chaque nouveau téléchargement reste à vérifier. Consultez `dsir_metadata(x)$query` pour connaître la source effective (`actual_backend`), la version de la règle (`policy_id`) et le motif du choix de legacy (`policy_reason`).

| Indicateur | Code GHO | Référence de la comparaison |
| --- | --- | --- |
| Incidence de la tuberculose | `MDG_0000000020` | Rapport mondial de l’OMS sur la tuberculose 2026 |
| Deuxième dose contre la rougeole, troisième dose de DTP | `MCV2`, `WHS4_100` | Révision 2025 des estimations WUENIC de l’OMS et de l’UNICEF |
| Mortalité infantile, des moins de cinq ans et néonatale | `MDG_0000000001`, `MDG_0000000007`, `WHOSIS_000003` | UN IGME via UNICEF SDMX |

Les autres requêtes automatiques consultent d’abord xMart. Un passage à legacy exige que le code soit absent du répertoire ou que l’indicateur entier soit vide, après vérification et avec des filtres compatibles. Un échec, un résultat filtré vide ou une couverture partielle ne provoquent aucun changement de source. DSIR ne complète jamais les lacunes avec une autre source.

Même sans filtre de dimension, un pays peut avoir plusieurs lignes pour la même année. Utilisez `keep_dimensions = TRUE` pour examiner le sexe, l’âge et les autres ventilations avant de sélectionner les totaux. Quand une table xMart comporte `DIM_PUBLISH_STATE_CODE`, DSIR n’accepte que les lignes `PUBLISHED`. Ce champ ne précise pas l’édition. Même après un filtrage, consultez `dsir_metadata(x)$result` pour distinguer un échec de la requête initiale d’une sélection réussie mais vide.

Si DSIR signale que seules les dimensions omises permettent de distinguer des observations, reprenez les données d’origine avec `keep_dimensions = TRUE`. Si l’année ne suffit pas à décrire la période, utilisez `keep_metadata = TRUE` pour examiner `time_detail` avant de comparer les années.

Le code est commun à la version anglaise. Les codes, les noms de champs et les libellés des sources restent inchangés. Pour commencer, consultez les [premiers pas avec DSIR](DSIR.html).

Vérifiez la couverture géographique même après une requête réussie. Le 19 décembre 2026, la série publiée dans xMart pour `NCDMORT3070` ne contenait aucune observation pour `COK`, `MHL`, `NIU`, `NRU`, `PLW` ou `TUV`, même sans filtre géographique. Signalez ces lacunes dans les comparaisons entre pays. Une estimation manquante ne signifie pas que la mortalité est nulle.

## Rechercher les codes GHO et conserver les dimensions nommées

<!-- chunk:2 -->

Le répertoire public fournit une route publiée et un identifiant d'indicateur. Les tables larges contiennent des dimensions nommées et des groupes de mesures numériques ; les tables longues contiennent des paires explicites de types et de membres de dimensions. DSIR convertit les deux formats vers ses colonnes brutes habituelles. `gho_clean()` conserve 15 colonnes par défaut. Les champs nommés facultatifs préservent le sens des catégories ; les métadonnées facultatives conservent les unités et une colonne `provider` pour chaque ligne.

Les observations GHO brutes contiennent `Provider` et l'attribut `who_provenance`. Les libellés manquants sont recherchés auprès du service enregistré, même si l'option de session a changé. Les origines inconnues de données importées restent à `NA`. Les positions peuvent différer des anciennes colonnes `Dim1`–`Dim3` ; préférez les filtres nommés.

Le répertoire xMart et l'ancien catalogue peuvent couvrir des codes et des versions de publication différents. Un code inconnu provoque un avertissement ; il n'est jamais remplacé par un code similaire. Les fonctions de requête GHO, y compris les horodatages, acceptent `backend`. Un argument explicite est prioritaire sur `DSIR.who_backend`, sans modifier cette option. Si l'option n'est pas définie, auto est utilisé. La recherche par mots-clés en mode auto consulte uniquement xMart. Utilisez `gho_indicators(backend = 'legacy')` pour explorer les codes propres à legacy et accéder au catalogue intégré daté si sa requête en ligne échoue. Employez le même backend pour rechercher les codes, les dimensions, les comptes, la couverture et les données.

Utilisez `gho_indicators("SDGSUICIDE", backend = "both")` pour consulter les deux répertoires. Un code partagé apparaît pour chaque source, xMart en premier. Pour télécharger les données, utilisez la source de la ligne choisie.

Un basculement automatique émet un avertissement et enregistre `requested_backend`, le `backend` utilisé et `fallback_reason` dans l'attribut `who_provenance`, y compris pour les résultats scalaires de comptage et de disponibilité. Il conserve les codes ISO3 ou régionaux connus de l'OMS et les filtres d'année, mais ne traduit ni les dimensions nommées ou positionnelles, ni les codes de zone M49 ou natifs. Ces filtres empêchent le basculement ; ils ne sont jamais supprimés. Pour la recherche de dimensions, seuls `SpatialDim`, `SpatialDimType`, `TimeDim` et `TimeDimType` permettent un basculement. Fixez le service pour utiliser ses conventions propres. Un horodatage manquant ne provoque pas de changement. La sélection est vérifiée à chaque appel.

<!-- chunk:3 -->

Une requête réussie sans observation correspondante produit un message d'information. Dans ce cas, `gho_has_data()` renvoie `FALSE` et `gho_count()` renvoie `0L`. Les échecs de requête ou de lecture produisent un avertissement et une table vide ou `NA`. Un code inconnu du répertoire xMart produit un avertissement. Après une réponse HTTP 404 de l'ancien service, DSIR vérifie le catalogue avant de signaler l'absence d'un indicateur. L'échec de cette vérification ne prouve pas l'absence. Les échecs de requête et de lecture ne déclenchent jamais de basculement automatique.

## Explorer les choix disponibles dans les GHE

<!-- chunk:4 -->

Les références officielles des années et des sexes sont petites. La liste géographique utilise les observations toutes causes, tous âges et sexes réunis de l'année la plus récente. Les listes d'âges et de causes utilisent un petit extrait du premier État Membre disponible selon l'ordre ISO3, afin d'éviter des regroupements coûteux sur toute la base. Ces listes servent à l'exploration ; `ghe_coverage()` vérifie la couverture réelle de la sélection. Certains codes d'âge observés n'ont pas de libellé dans la référence publiée ; leurs libellés restent manquants.

Les champs de cause `level`, `cause_group`, `rankable` et `single_cause` proviennent du fournisseur. Celui-ci ne publie pas de code parent ; un code de groupe ne constitue pas un code parent. N'additionnez pas un total hiérarchique à ses sous-catégories.

## Télécharger les mesures choisies

<!-- chunk:5 -->

Les effectifs sont exprimés en décès ou en années, les taux pour 100 000 habitants et les proportions en pourcentage. Les effectifs conservent les bornes d'incertitude publiées. L'API ne fournit pas de bornes pour les taux ou les proportions ; DSIR ne les reconstitue pas par calcul.

Un taux pour l'âge `TOTAL` est un taux brut ; un groupe quinquennal sélectionné donne un taux spécifique à l'âge. Les groupes d'âge agrégés peuvent se chevaucher : n'additionnez pas tous les groupes renvoyés pour obtenir un total.

`measure = NULL` renvoie toutes les mesures prises en charge sur des lignes distinctes. Le nombre de lignes source diffère donc du nombre de lignes de la table longue finale. La couverture compte les observations source. Les requêtes dont tous les filtres sont `NULL` sont refusées. Au-delà d'un million de lignes source, réduisez les filtres ou définissez explicitement `DSIR.who_max_rows`. Les filtres volumineux utilisent en interne une requête POST avec un corps texte.

## Téléchargements reproductibles et révisions des estimations

<!-- chunk:6 -->

Les références sont mises en cache en mémoire pendant dix minutes. `snapshot()` écrit uniquement dans le chemin choisi. Les versions des GHE peuvent réviser les années antérieures : les estimations de 2023 publiées par l'OMS en 2026 ne sont pas automatiquement comparables à l'ancienne publication de 2021. DSIR utilise `DEX_CMS/GHE_FULL`, et non les anciennes vues `GHE_FULL_FOCUS` ou `GHE_FULL_DD`.

## Population standard OMS 2026

Depuis DSIR 0.11.0, `who_std_pop` utilise la population standard OMS 2026. Le tableau officiel comprend 18 groupes d'âge jusqu'à `85+`. Les pourcentages arrondis totalisent 100,02 ; DSIR les normalise à 100. `std_million` représente des effectifs proportionnels ramenés à un million, sans arrondi à l'entier.

<!-- chunk:7 -->

L'ancien objet est remplacé. Regroupez les âges observés selon les groupes publiés avant d'appliquer les poids. Aucun découpage plus fin de `0-4` ou de `85+` n'est fourni. Source : [WHO/HSA/DDA/GHE/2026.4, tableau 1, page 6](https://cdn.who.int/media/docs/default-source/gho-documents/global-health-estimates/ghe2023_who_standard_population.pdf).

## Comparer les données GHO à une publication officielle

Utilisez `check_freshness = TRUE` lorsque vous téléchargez l’incidence de la tuberculose par pays (`"MDG_0000000020"`). DSIR compare les pays, les années, les estimations et les bornes d’incertitude aux [estimations officielles de l’OMS](https://www.who.int/teams/global-tuberculosis-programme/data). Les années antérieures sélectionnées sont également vérifiées.

<!-- chunk:8 -->

`verified` indique que les observations sélectionnées concordent avec la référence. `mismatch` indique des observations manquantes, supplémentaires ou des valeurs différentes. `unverified` signale que la vérification n’a pas pu aboutir ou que la requête sort du périmètre pris en charge. DSIR indique le résultat et renvoie les données du service sélectionné.

Pour la vaccination des enfants, comparez les pourcentages nationaux annuels aux estimations OMS/UNICEF de la couverture vaccinale nationale (WUENIC). DSIR associe `MCV2` à `IM_MCV2` à l’âge recommandé dans le pays et `WHS4_100` à `IM_DTP3` entre 12 et 23 mois. Consultez les [notes méthodologiques de l’OMS et de l’UNICEF](https://www.who.int/publications/m/item/WUENIC_notes) pour distinguer ces estimations des effectifs administratifs.

<!-- chunk:9 -->

Ce contrôle expérimental concerne les séries nationales annuelles sans ventilation. Une estimation manquante ne vaut pas zéro. Examinez l’édition de référence, la date du contrôle et les écarts avant de publier. Voir aussi [le cache et la reprise des lots](data-snapshots.html#offline-gho).

## Lire directement une publication officielle

La source expérimentale `backend = "release"` de `gho_data()` et de `gho_download()` permet de lire les estimations du programme. Le mode automatique ne la sélectionne jamais. Seules les estimations nationales annuelles sans ventilation sont prises en charge. Choisissez un seul programme par lot. Les recherches d’indicateurs et de dimensions utilisent toujours les répertoires GHO. Omettez `check_freshness = TRUE`. Cette option compare les données GHO à une référence et ne s’applique pas à une publication obtenue directement.

<!-- chunk:10 -->

L’année d’édition peut différer de l’année d’observation. Pour une édition fixe, DSIR vérifie l’empreinte SHA-256 du fichier source. Le contenu du service SDMX de l’UNICEF peut changer à chaque révision. Si le fichier attendu est indisponible, DSIR signale un échec sans lui substituer une autre édition ou un service GHO. Choisissez `"gtb-latest"` ou `"wuenic-latest"` pour obtenir la série actuellement diffusée par le producteur. Conservez les métadonnées de la publication avec les observations. Un lot avec `checkpoint` exige une édition fixe. Hors ligne, le cache restitue les données déjà téléchargées sans pouvoir détecter une nouvelle publication.

Étape suivante : [visualiser les indicateurs](visualizing-indicators.html).
