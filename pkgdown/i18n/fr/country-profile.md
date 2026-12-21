---
title: Créer un profil sanitaire national avec DSIR et Quarto
description: Produisez un rapport hors ligne, changez de pays et consultez les données de l’OMS avec DSIR.
output: rmarkdown::html_document
---

## Explorer un rapport

[Consultez les quatre exemples](https://shanlong-who.github.io/dsir-country-profile/fr/) et choisissez les Philippines. Comparez **Latest available** (dernière année disponible pour chaque indicateur) et **Common year** (année commune). La seconde option affiche les cinq estimations de 2024. Seul le tableau récapitulatif change.

Chaque rapport en anglais présente deux indicateurs de couverture vaccinale, la mortalité avant cinq ans, la mortalité néonatale et l’incidence de la tuberculose. Un navigateur suffit pour le lire.

Les quatre exemples utilisent deux sources. Conservez les [mentions de source et les conditions de réutilisation](https://shanlong-who.github.io/dsir-country-profile/data.html) lorsque vous diffusez des extraits.

- **La couverture vaccinale et la mortalité des enfants** proviennent de l’entrepôt de données de l’UNICEF. Les estimations de l’OMS et de l’UNICEF sur la vaccination (WUENIC) et celles du Groupe interorganisations des Nations Unies pour l’estimation de la mortalité juvénile (UN IGME) sont sous licence [CC BY 3.0 IGO](https://creativecommons.org/licenses/by/3.0/igo/).
- **L’incidence de la tuberculose** provient des Indicateurs du développement dans le monde (WDI) de la Banque mondiale, d’après le rapport de l’OMS sur la tuberculose dans le monde. La série WDI fournit uniquement des estimations ponctuelles. Consultez la licence [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) et les [conditions de la Banque mondiale](https://www.worldbank.org/ext/en/legal/terms-conditions/datasets).

## Préparer le projet

[Téléchargez le modèle Quarto](https://github.com/shanlong-who/dsir-country-profile/releases/latest/download/dsir-country-profile.zip), décompressez le fichier ZIP et ouvrez `dsir-country-profile.Rproj` dans RStudio. Installez d’abord R et Quarto. Avec une connexion Internet, exécutez une fois cette commande dans la console R.

<!-- chunk:1 -->

## Produire un rapport hors ligne

Ouvrez `country-profile.qmd` et cliquez sur **Render**. Le rapport des Philippines utilise les données fournies et ne nécessite pas DSIR. Ouvrez `outputs/country-profile.html`. Un nouveau rendu remplace ce fichier.

## Changer de pays et de période

Remplacez les paramètres en haut du document et relancez le rendu. Les données fournies couvrent les Philippines (PHL), la RDP lao (LAO), le Viet Nam (VNM) et la RPDC (PRK) de 2015 à 2025.

<!-- chunk:2 -->

Pour conserver un fichier distinct, exécutez cette commande dans le terminal de RStudio, à la racine du projet.

<!-- chunk:3 -->

## Interroger la base pour un autre pays

Pour les requêtes en ligne, exécutez `install.packages("DSIR")` dans la console R pour installer ou mettre à jour DSIR depuis le CRAN. Cet exemple utilise DSIR 1.0.0. Choisissez un code dans `DSIR::who_countries$iso3`. Avec une connexion Internet, essayez la Thaïlande dans le terminal.

<!-- chunk:4 -->

Le mode en ligne interroge le GHO de l’OMS via `gho_data()` avec `backend = "legacy"` et enregistre les rapports dans `outputs/live/`. Les estimations peuvent différer des exemples fournis. Vérifiez les définitions, les dates et les groupes de population avant d’interpréter les écarts. Si la requête échoue, le rendu s’arrête. Vérifiez la date du fichier existant.

## Interpréter les lacunes

Dans l’exemple complet de la RDP lao (2015–2025), la couverture par la deuxième dose de vaccin contre la rougeole (MCV2) manque en 2015 et 2016. La source indique 0 % en 2017. La courbe commence donc à zéro en 2017 et laisse les deux premières années vides.

Pour la RPDC, la série WDI ne contient aucune estimation de l’incidence de la tuberculose sur la période choisie. Le bouton de l’année commune est désactivé. Cette lacune ne permet pas de déduire le niveau d’incidence. Les bandes des graphiques de mortalité indiquent les bornes fournies par le groupe UN IGME.

## Conserver une copie reproductible

Le rendu en ligne laisse les exemples fournis intacts. La première commande lance une nouvelle requête et sauvegarde une copie locale. La seconde utilise cette copie pour produire le rapport hors ligne.

<!-- chunk:5 -->

Conservez le CSV et son fichier SHA-256 ensemble dans `data/local/`. Le script refuse de remplacer les fichiers existants. Dans **Sources & data**, relevez le fournisseur, les codes, le pays, la période et les dates de consultation. Citez le logiciel séparément.

Les licences des exemples couvrent uniquement les données fournies avec le modèle. Excluez des téléchargements publics les copies locales des données du GHO et les rapports qui en découlent. Vérifiez séparément leurs conditions de réutilisation avant toute diffusion.

## Comment avez-vous produit votre rapport ?

[Partagez votre expérience](https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml) en précisant si vous avez utilisé un exemple fourni ou récupéré des données avec DSIR. Ne joignez ni copies locales ni rapports privés. Le partage est facultatif. Votre ticket GitHub et votre nom d’utilisateur sont publics. Nous demandons un accord distinct pour répertorier un cas.
