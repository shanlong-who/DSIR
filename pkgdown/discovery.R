# Metadata for the generated site. Keep chart descriptions tied to chunk names
# so that reordering the tutorial does not change the meaning of a figure.
tutorial_alt <- function(chunk, language) {
  local_text <- function(en, zh, fr) switch(language, en = en, zh = zh, fr = fr)
  switch(chunk,
    "revision-chart" = local_text(
      "Country A crosses above 25 with revised estimates and falls below 25 with the extra year. Country B stays above 25.",
      "修订后的估计值使 A 国推算值超过 25，加入新一年后又低于 25。B 国三次都高于 25。",
      "Le pays A dépasse 25 après révision et repasse sous ce seuil avec une année de plus. Le pays B reste au-dessus de 25."),
    "wpr-chart" = local_text(
      "Extending the 2015 to 2025 trends, DTP3 coverage stays below 90% in Lao PDR and the Philippines, and above 90% in Viet Nam in 2030.",
      "按 2015 至 2025 年趋势推算，2030 年老挝和菲律宾的第三剂百白破疫苗接种率仍低于 90%，越南仍高于 90%。",
      "Si les tendances de 2015 à 2025 se poursuivent, la couverture du DTC3 en 2030 reste inférieure à 90 % en RDP lao et aux Philippines, et supérieure à 90 % au Viet Nam."),
    "target-path" = local_text(
      "With the simulated trends extended to 2030, country A is below the threshold of 25 deaths per 1,000 live births. Country B rises above it.",
      "模拟趋势延续到 2030 年时，A 国五岁以下儿童死亡率低于每千活产 25 例的目标，B 国则升至目标以上。",
      "En prolongeant les tendances fictives jusqu’en 2030, le pays A se situe sous le seuil de 25 décès pour 1 000 naissances vivantes. Le pays B le dépasse."),
    "first-chart" = local_text(
      "Practice data for the Philippines show vaccination coverage rising from 72% in 2022 to 77% in 2023 and 81% in 2024.",
      "练习用模拟数据中，菲律宾疫苗接种率从 2022 年的 72% 升至 2023 年的 77% 和 2024 年的 81%。",
      "Dans cet exemple fictif aux Philippines, la couverture vaccinale passe de 72 % en 2022 à 77 % en 2023 et à 81 % en 2024."),
    "s3-trend" = local_text(
      "The simulated risk of premature death from noncommunicable diseases in the Philippines falls from 2000 to 2023. Shading shows the range around the estimates.",
      "模拟数据中，菲律宾非传染性疾病过早死亡风险在 2000 至 2023 年间总体下降，阴影表示估计值的上下限。",
      "Aux Philippines, le risque simulé de décès prématuré par maladie non transmissible baisse entre 2000 et 2023. La bande indique les bornes des estimations."),
    "s3-compare" = local_text(
      "Simulated risks of premature death from noncommunicable diseases and their ranges in six countries in 2023, with the Philippines and Lao PDR listed first.",
      "六国 2023 年非传染性疾病过早死亡风险的模拟估计值及区间，菲律宾和老挝列在最前。",
      "Risques simulés de décès prématuré par maladie non transmissible et intervalles dans six pays en 2023, avec les Philippines et le Laos en tête de liste."),
    "ribbon" = local_text(
      "Simulated premature mortality from noncommunicable diseases falls in five countries and rises in Fiji from 2000 to 2023. Shaded bands show the ranges.",
      "模拟数据中，2000 至 2023 年非传染性疾病过早死亡风险在五国下降，在斐济上升。阴影表示估计区间。",
      "De 2000 à 2023, la mortalité prématurée simulée par maladie non transmissible baisse dans cinq pays et augmente aux Fidji. Les bandes indiquent les intervalles."),
    "dim-breakdown" = local_text(
      "From 2000 to 2023, simulated premature mortality from noncommunicable diseases is higher for men than for women in all six countries.",
      "模拟数据中，2000 至 2023 年六国男性的非传染性疾病过早死亡风险均高于女性。",
      "De 2000 à 2023, la mortalité prématurée simulée par maladie non transmissible est plus élevée chez les hommes que chez les femmes dans les six pays."),
    "forest" = local_text(
      "Points and intervals compare simulated premature mortality from noncommunicable diseases in 2023, highest in Fiji and lowest in Viet Nam.",
      "点和横线表示 2023 年非传染性疾病过早死亡风险的模拟估计值和区间，斐济最高，越南最低。",
      "Les points et les intervalles comparent la mortalité prématurée simulée par maladie non transmissible en 2023. Elle est la plus élevée aux Fidji et la plus faible au Viet Nam."),
    "dumbbell" = local_text(
      "Lines join simulated premature mortality from noncommunicable diseases in 2000 and 2023. Five countries show a decline and Fiji shows an increase.",
      "线段连接 2000 年与 2023 年非传染性疾病过早死亡风险的模拟值。五国下降，斐济上升。",
      "Les segments relient les valeurs simulées de la mortalité prématurée par maladie non transmissible en 2000 et 2023. Elle diminue dans cinq pays et augmente aux Fidji."),
    stop("Missing tutorial figure description: ", chunk))
}

page_description <- function(document, page, language) {
  description <- xml_attr(xml_find_first(document, "//head/meta[@name='description']"), "content")
  if (!is.na(description) && nzchar(trimws(description))) {
    return(trimws(gsub("[[:space:]]+", " ", description)))
  }
  local_text <- function(en, zh, fr) switch(language, en = en, zh = zh, fr = fr)
  switch(page,
    "404.html" = local_text(
      "This page could not be found. Return to the DSIR homepage or search the documentation.",
      "找不到此页面。请返回 DSIR 首页或搜索文档。",
      "Page introuvable. Revenez à l’accueil de DSIR ou recherchez une rubrique dans la documentation."),
    "authors.html" = local_text(
      "Find the authors of DSIR and the recommended citation for the R package.",
      "查看 DSIR 的作者和 R 包的推荐引用格式。",
      "Consultez la liste des auteurs et la citation recommandée pour le package R DSIR."),
    "LICENSE-text.html" = local_text(
      "Check the copyright holder and year for the MIT licence of DSIR.",
      "查看 DSIR 的 MIT 许可证所列的版权持有人和年份。",
      "Consultez le titulaire et l’année du droit d’auteur pour la licence MIT de DSIR."),
    "articles/index.html" = local_text(
      "Follow DSIR tutorials to retrieve WHO and UN data, check coverage, compare countries and plot health indicators in R.",
      "通过 DSIR 教程学习如何用 R 获取世卫组织和联合国数据、检查数据覆盖情况、比较各国并绘制卫生指标图表。",
      "Les tutoriels DSIR expliquent comment obtenir les données de l’OMS et de l’ONU, vérifier leur couverture et comparer les pays avec R."),
    "articles/technical-overview.html" = local_text(
      "Explore DSIR data structures, source metadata, coverage checks and worked examples in R.",
      "了解 DSIR 的数据结构、来源元数据和覆盖情况检查方法，查看完整的 R 示例。",
      "Découvrez les structures de données, les métadonnées et les contrôles de couverture de DSIR à travers des exemples en R."),
    "reference/index.html" = local_text(
      "Browse DSIR functions and datasets by task, with arguments and examples for global health data analysis in R.",
      "按任务查找 DSIR 函数和数据集，查看用于全球卫生数据分析的 R 参数说明和示例。",
      "Parcourez les fonctions et les jeux de données de DSIR par tâche, avec les arguments et des exemples en R."),
    "news/index.html" = local_text(
      "Read about new features, fixes and changes to DSIR by package version.",
      "按版本查看 DSIR 新增的功能、修复的问题和其他变化。",
      "Découvrez les nouveautés, les corrections et les changements apportés à chaque version de DSIR."),
    xml_text(xml_find_first(document, "//main//p[normalize-space()]"), trim = TRUE))
}

finish_metadata <- function(document, language, page, relative, base.url) {
  for (figure in xml_find_all(document, "//main//img[contains(@src, '_files/figure-html/')]")) {
    chunk <- sub("-[0-9]+\\.[^.]+$", "", basename(xml_attr(figure, "src")))
    xml_set_attr(figure, "alt", tutorial_alt(chunk, language))
  }
  head <- xml_find_first(document, "//head")
  title <- xml_text(xml_find_first(head, "title"), trim = TRUE)
  if (page == "index.html") {
    title <- sub(" • DSIR$", "", title)
    xml_set_text(xml_find_first(head, "title"), title)
  }
  description <- page_description(document, page, language)
  stopifnot(!is.na(description), nzchar(description))
  image <- paste0(base.url, "reference/figures/logo.png")
  url <- paste0(base.url, relative)
  xml_remove(xml_find_all(head, "meta[@name='description' or starts-with(@property, 'og:')]"))
  xml_add_child(head, "meta", name = "description", content = description)
  properties <- list(title = title, description = description, image = image, url = url, type = "website")
  for (key in names(properties)) {
    xml_add_child(head, "meta", property = paste0("og:", key), content = properties[[key]])
  }
  if (page == "404.html") {
    xml_remove(xml_find_all(head, "meta[@name='robots']"))
    xml_add_child(head, "meta", name = "robots", content = "noindex")
  }
  if (page == "index.html") {
    xml_remove(xml_find_all(document, "//div[@class='page-header']//img[@class='logo']"))
    metadata <- list(
      "@context" = "https://schema.org", "@type" = "SoftwareSourceCode",
      name = "DSIR", description = description, programmingLanguage = "R",
      version = read.dcf("DESCRIPTION", fields = "Version")[1L, 1L],
      inLanguage = xml_attr(xml_find_first(document, "//html"), "lang"),
      url = url, image = image, codeRepository = "https://github.com/shanlong-who/DSIR",
      license = "https://opensource.org/license/mit")
    json <- as.character(jsonlite::toJSON(metadata, auto_unbox = TRUE))
    xml_add_child(head, "script", gsub("<", "\\u003c", json, fixed = TRUE),
                  type = "application/ld+json")
  }
  invisible(document)
}

# The linked release and the R code used to build preview pages can differ.
inventory_digest <- function(root) {
  scripts <- sort(list.files(path(root, "R"), pattern = "\\.R$"), method = "radix")
  files <- c("DESCRIPTION", "NAMESPACE", paste0("R/", scripts))
  hashes <- vapply(file.path(root, files), source_hash, character(1))
  digest(paste(files, hashes, collapse = "\n"), algo = "sha256", serialize = FALSE)
}

build_inventory <- function(root, destination, base.url) {
  package <- read.dcf(path(root, "DESCRIPTION"), fields = c("Package", "Version"))
  home <- paste(read_utf8(path(root, "pkgdown/index.md")), collapse = "\n")
  # The homepage pins the commit containing the documented R functions.
  revision <- regmatches(home, gregexpr('(?<=/DSIR/tree/)[0-9a-f]{40}(?=/R")',
                                       home, perl = TRUE))[[1L]]
  stopifnot(length(revision) == 1L)
  exports <- grep("^export\\(", read_utf8(path(root, "NAMESPACE")), value = TRUE)
  exports <- sub("^export\\(([^)]+)\\)$", "\\1", exports)

  # One Rd topic can document several exports. Resolve aliases to that topic
  # and extract only the matching usage, without loading an installed DSIR.
  entries <- list()
  for (file in dir_ls(path(root, "man"), glob = "*.Rd")) {
    rd <- tools::parse_Rd(file, encoding = "UTF-8")
    field <- function(tag) {
      nodes <- Filter(function(x) identical(attr(x, "Rd_tag"), tag), rd)
      vapply(nodes, function(x) trimws(paste(unlist(x), collapse = "")), character(1))
    }
    public <- intersect(exports, field("\\alias"))
    if (!length(public)) next
    topic <- tools::file_path_sans_ext(basename(file))
    usage <- strsplit(field("\\usage"), "\n[[:blank:]]*\n")[[1L]]
    for (name in public) {
      signature <- usage[startsWith(usage, paste0(name, "("))]
      stopifnot(length(signature) == 1L, is.null(entries[[name]]))
      call <- parse(text = signature, keep.source = FALSE)[[1L]]
      entries[[name]] <- list(
        name = name, title = field("\\title"), signature = deparse1(call),
        url = paste0(base.url, "reference/", topic, ".html"))
    }
  }
  stopifnot(setequal(names(entries), exports))
  inventory <- list(package = package[1L, "Package"], version = package[1L, "Version"],
                    revision = revision[[1L]], revision_version = package[1L, "Version"],
                    source_sha256 = inventory_digest(root),
                    functions = unname(entries[exports]))
  jsonlite::write_json(inventory, path(destination, "functions.json"),
                       auto_unbox = TRUE, pretty = TRUE)
  llms <- path(destination, "llms.txt")
  link <- paste0(base.url, "functions.json")
  if (!any(grepl(link, read_utf8(llms), fixed = TRUE))) {
    cat("\n\n## Function inventory\n\n- [Exported R functions](", link,
        "): Signatures and reference pages for this build. The linked release is identified by revision_version and revision. The source_sha256 field fingerprints the local inputs.\n",
        sep = "", file = llms, append = TRUE)
  }
  invisible(inventory)
}
