# Validate generated multilingual pages and shared examples without live APIs.
# Run after building: Rscript pkgdown/validate-site.R [destination]
source("pkgdown/build-site.R")

validate_multilingual_site <- function(destination = "docs") {
  check_translations()
  destination <- path_abs(destination)
  validate_site_sources(destination)
  labels <- read_yaml("pkgdown/i18n/navigation.yml")
  version <- unname(read.dcf("DESCRIPTION", fields = "Version")[1L, "Version"])
  expected.functions <- paste0(guide_functions(), "()")
  failures <- character()
  check <- function(condition, message) {
    if (!isTRUE(condition)) failures <<- c(failures, message)
  }

  base.url <- read_yaml("_pkgdown.yml")$url
  sitemap <- read_xml(path(destination, "sitemap.xml"))
  urls <- xml_text(xml_find_all(sitemap, "//*[local-name()='loc']"))
  check(!anyDuplicated(urls) && length(urls) == 3L * (length(translated_pages) - 1L),
        "Unexpected sitemap size or duplicate URLs")
  inventory <- jsonlite::read_json(path(destination, "functions.json"), simplifyVector = TRUE)
  exports <- setdiff(guide_functions(), c("plot", "print", "summary"))
  check(identical(sort(inventory$functions$name), exports), "Function inventory differs from NAMESPACE")
  check(identical(inventory$version, version) && grepl("^[a-f0-9]{40}$", inventory$revision),
        "Missing package version or revision")
  check(identical(inventory$source_sha256, inventory_digest(".")) &&
          identical(inventory$revision_version, version),
        "Incorrect inventory source digest or linked release version")
  check(all(inventory$functions$url %in% urls) && all(nzchar(inventory$functions$signature)),
        "Missing function signature or invalid reference URL")
  check(any(grepl(paste0(base.url, "functions.json"), read_utf8(path(destination, "llms.txt")),
                  fixed = TRUE)), "Documentation index lacks the inventory link")
  articles <- unlist(lapply(read_yaml("_pkgdown.yml")$articles, function(x) basename(x$contents)))
  topics <- translations(".", "topics")
  for (language in c("en", "zh", "fr")) {
    prefix <- if (language == "en") "" else paste0(language, "/")
    entries <- jsonlite::read_json(path(destination, prefix, "search.json"))
    targets <- vapply(entries, function(x) {
      if (is.character(x$path) && length(x$path) == 1L) x$path else ""
    }, character(1))
    check(length(targets) > 0L && all(startsWith(targets, paste0(base.url, prefix))) &&
            all(targets %in% urls), paste("Invalid search destination:", language))
    for (topic in c("gho_info", "gho_download", "dsir_profile", "who_areas", "dsir_citation",
                    "dsir_map_cache", "dsir_map_status", "dsir_map_update",
                    "dsir_trend", "dsir_project", "dsir_target", "dsir_assess",
                    "dsir_compare", "required_aarr", "dsir_preflight", "dsir_sensitivity")) {
      target <- paste0(base.url, prefix, "reference/", topic, ".html")
      check(target %in% targets, paste("Missing search result:", target))
    }
    for (page in translated_pages) {
      relative <- paste0(prefix, page)
      file <- path(destination, relative)
      check(file_exists(file), paste("Missing page:", relative))
      if (!file_exists(file)) next
      document <- read_html(file, encoding = "UTF-8")
      if (language == "zh") {
        credit <- xml_find_first(document, "//footer/div[@class='pkgdown-footer-left']/p")
        check(identical(xml_text(credit), "开发者：丁善龙") &&
              identical(xml_attr(xml_find_first(credit, "a"), "href"), "https://github.com/shanlong-who"),
              paste("Incorrect Chinese developer credit:", relative))
      }
      terms <- switch(page,
        "articles/data-snapshots.html" = c("max_stale", "on_failure", "checkpoint",
          "resume", "dsir_citation", "check_freshness"),
        "articles/ghe-xmart.html" = c("IM_MCV2", "IM_DTP3", "WHS4_100"),
        "articles/technical-overview.html" = c("dsir_citation", "checkpoint", "only", "dsir_assess", version),
        "articles/projections.html" = c("dsir_trend", "dsir_project", "dsir_target", "dsir_assess",
          "required_aarr", "dsir_compare", "3.2.1", "3.2.2", "logit", version,
          "dsir_preflight", "dsir_sensitivity", "compact", "rounding_risk", "revision"),
        "reference/gho_download.html" = c("max_age", "max_stale", "checkpoint", "resume"),
        "reference/gho_data.html" = c("cache_dir", "on_failure", "check_freshness"),
        "reference/dsir_citation.html" = c("text", "table"),
        "news/index.html" = c("1.0.0", "dsir_citation", "resume", version, "dsir_compare"),
        character())
      if (length(terms)) {
        content <- xml_text(xml_find_first(document, "//main"))
        for (term in terms) check(grepl(term, content, fixed = TRUE),
          paste("Missing data workflow guidance:", term, relative))
      }
      if (page %in% c("reference/dsir_map_status.html", "reference/dsir_map.html",
                      "articles/visualizing-indicators.html")) {
        required <- switch(page,
          "reference/dsir_map_status.html" = c("outside_extent", "unverified", "spatial", "WPR"),
          "reference/dsir_map.html" = c("repair", "FALSE"),
          c("outside_extent", "WPR", "repair", "unverified"))
        content <- xml_text(xml_find_first(document, "//main"))
        for (term in required) check(grepl(term, content, fixed = TRUE),
          paste("Missing map guidance:", term, relative))
      }
      check((paste0(base.url, relative) %in% urls) == (page != "404.html"),
            paste("Incorrect sitemap membership:", relative))
      if (page == "404.html") {
        check(length(xml_find_all(document, "//meta[@name='robots' and contains(@content,'noindex')]")) == 1L,
              paste("Indexable error page:", relative))
      }
      for (key in c("@name='description'", "@property='og:title'", "@property='og:description'",
                    "@property='og:image'", "@property='og:url'")) {
        value <- xml_attr(xml_find_all(document, paste0("//head/meta[", key, "]")), "content")
        check(length(value) == 1L && nzchar(trimws(value)), paste("Invalid metadata:", key, relative))
      }
      check(!length(xml_find_all(document, "//img[not(@alt)] | //img[contains(@class,'r-plt') and @alt='']")),
            paste("Missing image description:", relative))
      badges <- xml_find_all(document, "//small//a[code and contains(@href, '/DSIR/blob/')]")
      for (badge in badges) {
        source.path <- sub("^.*/DSIR/blob/main/", "", xml_attr(badge, "href"))
        check(file_exists(source.path), paste("Missing source file:", relative, source.path))
      }
      menu.links <- xml_attr(xml_find_all(document, "//ul[@aria-labelledby='dropdown-tutorials']//a"), "href")
      check(identical(basename(menu.links), paste0(c(articles, "index"), ".html")),
            paste("Incorrect tutorial menu:", relative))
      if (page == "articles/index.html") {
        entries <- xml_find_all(document, "//main//dl/dt/a")
        summaries <- trimws(xml_text(xml_find_all(document, "//main//dl/dd")))
        check(identical(basename(xml_attr(entries, "href")), paste0(articles, ".html")) &&
                length(summaries) == length(articles) && all(nzchar(summaries)),
              paste("Incomplete tutorial index:", relative))
      }
      if (language != "en" && startsWith(page, "reference/") && page != "reference/index.html") {
        id <- tools::file_path_sans_ext(basename(page))
        title <- topics[[language]][match(id, topics$id)]
        check(grepl(title, xml_text(xml_find_first(document, "//main//h1")), fixed = TRUE),
              paste("Missing localized reference title:", relative))
        # pkgdown adds a localized comment above each S3 signature.
        examples <- function(doc) {
          code <- xml_text(xml_find_all(doc, "//main//pre"))
          gsub("(?m)^# [^\\n]*S3[^\\n]*", "", code, perl = TRUE)
        }
        original <- read_html(path(destination, page), encoding = "UTF-8")
        check(identical(examples(document), examples(original)), paste("Changed usage or examples:", relative))
      }
      if (page %in% c("index.html", "articles/DSIR.html", "articles/function-guide.html",
                      "articles/technical-overview.html", "articles/country-profile.html")) {
        main <- xml_text(xml_find_first(document, "//main"))
        check(grepl('install.packages("DSIR")', main, fixed = TRUE) &&
              grepl("CRAN", main, fixed = TRUE) && grepl("1.0.0", main, fixed = TRUE),
              paste("Check CRAN installation guidance:", relative))
      }
      if (page %in% c("index.html", "articles/technical-overview.html", "articles/projections.html")) {
        main <- xml_text(xml_find_first(document, "//main"))
        check(grepl("remotes::install_github", main, fixed = TRUE) &&
              grepl(paste0("@v", version), main, fixed = TRUE) &&
              grepl("1.0.0", main, fixed = TRUE),
              paste("Missing versioned GitHub installation guidance:", relative))
      }
      if (page %in% c("index.html", "articles/technical-overview.html",
                      "articles/function-guide.html", "articles/country-profile.html")) {
        form <- "https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml"
        link <- xml_find_all(document, paste0("//main//a[@href='", form, "']"))
        caption <- c(en = "Share your experience", zh = "分享使用经验", fr = "Partagez votre expérience")
        notice <- c(en = "Sharing is voluntary. Your GitHub issue and username are public.",
                    zh = "分享完全自愿。GitHub 议题和用户名都会公开。",
                    fr = "Le partage est facultatif. Votre ticket GitHub et votre nom d’utilisateur sont publics.")
        permission <- c(en = "We ask for separate permission to list a case.",
                        zh = "收录案例需要你另行授权。",
                        fr = "Nous demandons un accord distinct pour répertorier un cas.")
        # Pandoc may wrap a link label across lines.
        page_text <- function(node) trimws(gsub("[[:space:]]+", " ", xml_text(node)))
        body <- page_text(xml_find_first(document, "//main"))
        check(length(link) == 1L && page_text(link) == caption[[language]] &&
                grepl(notice[[language]], body, fixed = TRUE) &&
                grepl(permission[[language]], body, fixed = TRUE),
              paste("Check the public use case link and notice:", relative))
      }
      if (page == "index.html") {
        schema <- xml_text(xml_find_first(document, "//script[@type='application/ld+json']"))
        check(jsonlite::validate(schema) && jsonlite::fromJSON(schema)[["@type"]] == "SoftwareSourceCode",
              paste("Invalid homepage structured data:", relative))
        source.url <- paste0("https://github.com/shanlong-who/DSIR/tree/", inventory$revision, "/R")
        check(source.url %in% xml_attr(xml_find_all(document, "//main//a[@href]"), "href"),
              paste("R function source mismatch:", relative))
        check(!length(xml_find_all(document, "//main//a[starts-with(@href, 'mailto:DSIR@')]")),
              paste("GitHub version parsed as an email address:", relative))
        install.code <- trimws(xml_text(xml_find_all(document,
          "(//main//div[@class='dsi-install'])[1]//pre")))
        check(length(install.code) == 2L &&
              identical(install.code[1L], 'install.packages("DSIR")') &&
              grepl("remotes::install_github", install.code[2L], fixed = TRUE) &&
              grepl("shanlong-who/DSIR@main", install.code[2L], fixed = TRUE),
              paste("Expected CRAN first and GitHub second:", relative))
        note <- xml_find_first(document, "//main//p[@class='dsi-project-note']")
        check(grepl(version, xml_text(note), fixed = TRUE) &&
              grepl("1.0.0", xml_text(note), fixed = TRUE) &&
              length(xml_find_all(note, "./a[@href='articles/projections.html']")) == 1L &&
              length(xml_find_all(note, "./a[@href='news/index.html']")) == 1L,
              paste("Check homepage release announcement:", relative))
        release <- xml_text(xml_find_first(document, "//*[@id='development-roadmap']"))
        check(grepl(version, release, fixed = TRUE), paste("Incorrect release on homepage:", relative))
      }
      if (page %in% c("index.html", "articles/country-profile.html")) {
        links <- xml_attr(xml_find_all(document, "//main//a[@href]"), "href")
        project <- "https://shanlong-who.github.io/dsir-country-profile/"
        download <- "https://github.com/shanlong-who/dsir-country-profile/releases/latest/download/dsir-country-profile.zip"
        credits <- c(paste0(project, "data.html"),
          "https://creativecommons.org/licenses/by/3.0/igo/",
          "https://creativecommons.org/licenses/by/4.0/",
          "https://www.worldbank.org/ext/en/legal/terms-conditions/datasets")
        check(all(c(paste0(project, prefix), download, credits) %in% links),
              paste("Missing localized project, ZIP or data attribution link:", relative))
        if (page == "index.html") {
          kit <- paste0("https://shanlong-who.github.io/", c("kit/", "atlas/", "teach/", "ai/"), prefix)
          shortcuts <- xml_find_all(document, "//main//nav[@class='dsi-kit']//a")
          check(identical(xml_attr(shortcuts, "href"), kit),
                paste("Check localized Field Kit links:", relative))
          check("articles/country-profile.html" %in% links, paste("Missing project tutorial:", relative))
          check(all(c("https://data.unicef.org/resources/dataset/immunization/",
                      paste0(project, "reports/PHL.html")) %in% links),
                paste("Missing chart source or example report:", relative))
          chart <- xml_find_first(document, "//main//img[contains(@src,'mcv2-preview.png')]")
          check(isTRUE(grepl("54.*71.*95", xml_attr(chart, "alt"))),
                paste("Check MCV2 labels against the UNICEF illustration:", relative))
        } else {
          check(grepl("save-snapshot.R THA", xml_text(document), fixed = TRUE),
                paste("Missing snapshot example:", relative))
          check(all(c("outputs/live/", "data/local/") %in%
                      xml_text(xml_find_all(document, "//main//code"))),
                paste("Missing local GHO data or report path:", relative))
        }
      }
      if (page == "articles/function-guide.html") {
        functions <- xml_text(xml_find_all(document, "//tbody/tr/td[1]//code"))
        check(identical(sort(functions), sort(expected.functions)), paste("Incomplete function guide:", relative))
      }
      check(length(xml_find_all(document, "//pre//span[@class='dsi-english-label'] | //code//span[@class='dsi-english-label']")) == 0L,
            paste("Language label changes copied code:", relative))
      expected.lang <- c(en = "en", zh = "zh-CN", fr = "fr")[[language]]
      check(identical(xml_attr(xml_find_first(document, "//html"), "lang"), expected.lang),
            paste("Incorrect document language:", relative))
      skip.label <- xml_text(xml_find_first(document, "//a[@class='visually-hidden-focusable']"))
      check(identical(skip.label, labels[[language]]$skip),
            paste("Untranslated interface; check the system message locale:", relative))
      check(!grepl("<!-- chunk:", paste(read_utf8(file), collapse = "\n"), fixed = TRUE),
            paste("Unresolved code marker:", relative))
      alternates <- xml_find_all(document, "//link[@rel='alternate']")
      check(length(alternates) == 4L, paste("Missing language alternates:", relative))
      canonical <- xml_attr(xml_find_first(document, "//link[@rel='canonical']"), "href")
      check(endsWith(canonical, relative), paste("Incorrect canonical URL:", relative))
      icons <- xml_find_all(document, "//link[@rel='icon' or @rel='shortcut icon' or @rel='apple-touch-icon']")
      check(length(icons) > 0L && all(grepl("\\.png$", xml_attr(icons, "href"))),
            paste("Brand icons must use PNG:", relative))

      links <- xml_find_all(document, "//a[@href]")
      for (link in links) {
        href <- xml_attr(link, "href")
        if (grepl("^([a-zA-Z][a-zA-Z0-9+.-]*:|//)", href)) next
        target <- sub("[?#].*$", "", href)
        resolved <- if (nzchar(target)) path_norm(path(path_dir(file), URLdecode(target))) else file
        check(file_exists(resolved), paste("Broken link:", relative, "->", href))
        if (grepl("#", href, fixed = TRUE) && file_exists(resolved) &&
            grepl("\\.html$", resolved)) {
          anchor <- URLdecode(sub("^[^#]*#", "", href))
          if (nzchar(anchor)) {
            target.doc <- if (resolved == file) document else read_html(resolved)
            ids <- xml_attr(xml_find_all(target.doc, "//*[@id]"), "id")
            check(anchor %in% ids, paste("Missing anchor:", relative, "->", href))
          }
        }
      }

      assets <- xml_find_all(document, paste0("//img[@src] | //script[@src] | ",
        "//link[@rel='stylesheet' or @rel='icon' or @rel='apple-touch-icon' or @rel='manifest']"))
      for (asset in assets) {
        href <- xml_attr(asset, if (xml_name(asset) == "link") "href" else "src")
        if (grepl("^([a-zA-Z][a-zA-Z0-9+.-]*:|//)", href)) next
        resolved <- path_norm(path(path_dir(file), sub("[?#].*$", "", href)))
        check(file_exists(resolved), paste("Missing asset:", relative, "->", href))
      }

      menu <- xml_find_all(document, "//ul[@aria-labelledby='dropdown-language']//a")
      check(length(menu) == 3L, paste("Incorrect language menu:", relative))
      if (length(menu) == 3L) {
        for (i in seq_along(menu)) {
          link <- xml_attr(menu[[i]], "href")
          target <- if (startsWith(link, base.url)) {
            path_norm(path(destination, substring(link, nchar(base.url) + 1L)))
          } else path_norm(path(path_dir(file), link))
          expected <- path_norm(path(destination, c("", "zh/", "fr/")[i], page))
          check(target == expected, paste("Language switch loses current page:", relative))
        }
      }
    }
  }

  # The two locales must execute exactly the existing source chunks, including
  # hidden setup, evaluation guards, plot sizes and random seeds.
  for (language in c("zh", "fr")) {
    for (article in translated_articles) {
      template <- path("pkgdown/i18n", language, paste0(article, ".md"))
      source <- article_source(".", article)
      generated <- tempfile(fileext = ".Rmd")
      writeLines(assemble_article(template, source), generated, useBytes = TRUE)
      actual <- extract_chunks(generated)
      # The website-only guide also shares its YAML and terminal examples.
      if (article != "country-profile") {
        actual <- Filter(function(chunk) grepl("^```\\{r", chunk[[1L]]), actual)
      }
      check(identical(actual, extract_chunks(source)), paste("Example code differs:", template))
    }
  }

  if (length(failures)) stop(paste(unique(failures), collapse = "\n"), call. = FALSE)
  message("Validated ", 3L * length(translated_pages),
    " multilingual pages, including release versions, function guides and shared R chunks.")
  invisible(TRUE)
}

if (sys.nframe() == 0L) {
  arguments <- commandArgs(trailingOnly = TRUE)
  validate_multilingual_site(if (length(arguments)) arguments[[1L]] else "docs")
}
