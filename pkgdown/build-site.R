# Build English, Chinese and French editions of the DSIR website.
# Run from the package root: Rscript pkgdown/build-site.R [destination]
library(pkgdown)
library(rmarkdown)
library(xml2)
library(yaml)
library(digest)
library(fs)
library(withr)
source("pkgdown/site-sources.R")
source("pkgdown/localize.R")
source("pkgdown/discovery.R")

translated_articles <- c("DSIR", "ghe-xmart", "visualizing-indicators", "projections",
  "function-guide", "country-trend-matrix", "data-snapshots", "country-profile")

article_source <- function(root, article) {
  folder <- if (article == "country-profile") "vignettes/articles" else "vignettes"
  file.path(root, folder, paste0(article, ".Rmd"))
}

read_utf8 <- function(path) {
  readLines(path, warn = FALSE, encoding = "UTF-8")
}

source_hash <- function(path) {
  digest(paste(read_utf8(path), collapse = "\n"), algo = "sha256",
         serialize = FALSE)
}

extract_chunks <- function(path) {
  lines <- read_utf8(path)
  fences <- which(grepl("^```", lines))
  stopifnot(length(fences) %% 2L == 0L)
  lapply(seq.int(1L, length(fences), by = 2L), function(i) {
    lines[seq.int(fences[i], fences[i + 1L])]
  })
}

assemble_article <- function(template, source) {
  lines <- read_utf8(template)
  chunks <- extract_chunks(source)
  markers <- grep("^<!-- chunk:[0-9]+ -->$", lines)
  numbers <- as.integer(sub("^<!-- chunk:([0-9]+) -->$", "\\1", lines[markers]))
  if (!identical(numbers, seq_along(chunks))) {
    stop("Every source chunk must occur once, in source order: ", template)
  }
  result <- lapply(seq_along(lines), function(i) {
    if (i %in% markers) chunks[[numbers[match(i, markers)]]] else lines[i]
  })
  unlist(result, use.names = FALSE)
}

guide_functions <- function(root = ".") {
  exports <- grep("^export\\(", read_utf8(file.path(root, "NAMESPACE")), value = TRUE)
  sort(c(sub("^export\\(([^)]+)\\)$", "\\1", exports), "plot", "print", "summary"))
}

check_translations <- function(root = ".") {
  manifest <- read_yaml(file.path(root, "pkgdown/i18n/sources.yml"))
  for (source in names(manifest)) {
    if (!identical(source_hash(file.path(root, source)), manifest[[source]])) {
      stop("English source changed; review both translations and update ",
           "pkgdown/i18n/sources.yml: ", source)
    }
  }
  for (language in c("zh", "fr")) {
    for (article in translated_articles) {
      assemble_article(file.path(root, "pkgdown/i18n", language,
                                 paste0(article, ".md")),
                       article_source(root, article))
    }
  }
  guides <- c(file.path(root, "vignettes/function-guide.Rmd"),
    file.path(root, "pkgdown/i18n", c("zh", "fr"), "function-guide.md"))
  for (guide in guides) {
    pattern <- "^\\| `([a-z0-9_.]+)\\(\\)` \\|"
    rows <- grep(pattern, read_utf8(guide), value = TRUE)
    functions <- sort(sub(paste0(pattern, ".*$"), "\\1", rows))
    if (!identical(functions, guide_functions(root))) {
      stop("Each public function must appear once in the guide: ", guide)
    }
  }
  invisible(TRUE)
}

translate_home <- function(root, language) {
  text <- paste(read_utf8(file.path(root, "pkgdown/index.md")), collapse = "\n")
  dictionary <- read_yaml(file.path(root, "pkgdown/i18n/home.yml"))
  # Long phrases precede their component words, so replacements cannot overlap.
  order <- order(nchar(vapply(dictionary, `[[`, character(1), "en")), decreasing = TRUE)
  for (entry in dictionary[order]) {
    if (!grepl(entry$en, text, fixed = TRUE)) {
      stop("Homepage translation no longer matches: ", entry$en)
    }
    text <- gsub(entry$en, entry[[language]], text, fixed = TRUE)
  }
  text
}

translated_pages <- c("index.html", "articles/index.html", "news/index.html",
  "404.html", "authors.html", "LICENSE-text.html",
  "reference/index.html", "articles/technical-overview.html",
  paste0("reference/", translations(".", "topics")$id, ".html"),
  paste0("articles/", translated_articles, ".html"))

relative_link <- function(target, current) {
  as.character(path_rel(target, start = path_dir(current)))
}

finish_language_pages <- function(destination, language, labels, base.url) {
  prefix <- if (language == "en") "" else paste0(language, "/")
  files <- if (language == "en") {
    candidates <- dir_ls(destination, recurse = TRUE, glob = "*.html")
    candidates[!grepl("^(zh|fr)/", path_rel(candidates, start = destination))]
  } else {
    path(destination, language, translated_pages)
  }
  for (file in files) {
    relative <- as.character(path_rel(file, start = destination))
    page <- if (language == "en") relative else substring(relative, nchar(prefix) + 1L)
    document <- read_html(file, encoding = "UTF-8")
    # pkgdown also emits minimal redirect documents without a page template.
    if (length(xml_find_all(document, "//meta[translate(@http-equiv, 'REFSH', 'refsh')='refresh']"))) next
    # The documentation may be newer than the tag with the same package version.
    sources <- xml_find_all(document,
      "//small//a[code and starts-with(@href, 'https://github.com/shanlong-who/DSIR/blob/')]")
    xml_set_attr(sources, "href", sub("/blob/[^/]+/", "/blob/main/", xml_attr(sources, "href")))
    # The source badge is a link label, separate from the code users copy.
    code.text <- function() xml_text(xml_find_all(document,
      "//pre | //code[not(ancestor::pre) and not(ancestor::a[contains(@href, '/blob/main/')])]"))
    code.before <- code.text()
    xml_set_attr(xml_find_first(document, "//html"), "lang", labels$html_lang)

    menu <- xml_find_first(document, "//ul[li/a[normalize-space(.)='English']]")
    if (inherits(menu, "xml_missing")) stop("Language menu missing: ", file)
    # pkgdown derives dropdown IDs from translated text, which can collide for
    # Chinese labels. Give the language selector a stable, unique accessible ID.
    xml_set_attr(menu, "aria-labelledby", "dropdown-language")
    xml_set_attr(xml_find_first(menu, "../button"), "id", "dropdown-language")
    guides <- xml_find_first(document, "//div[@id='navbar']//ul[li/a[contains(@href, 'articles/function-guide.html') or @href='function-guide.html']]")
    xml_set_attr(guides, "aria-labelledby", "dropdown-tutorials")
    xml_set_attr(xml_find_first(guides, "../button"), "id", "dropdown-tutorials")
    if (page == "articles/index.html") {
      xml_set_text(xml_find_first(document, "//main//h1"), labels$tutorials)
      xml_set_text(xml_find_first(document, "//head/title"), paste0(labels$tutorials, " • DSIR"))
      xml_add_sibling(xml_find_first(document, "//main/div[@class='page-header']"),
                      "p", labels$introduction, .where = "after")
    }
    if (language == "zh") {
      names <- xml_find_all(document, "//text()[contains(., 'Shanlong Ding') and not(ancestor::pre or ancestor::code or ancestor::script)]")
      for (name in names) xml_set_text(name, gsub("Shanlong Ding", "丁善龙", xml_text(name), fixed = TRUE))
      # A Chinese footer credit is a label followed by the linked name.
      credit <- xml_find_first(document, "//footer/div[@class='pkgdown-footer-left']/p[a[.='丁善龙']]")
      if (!inherits(credit, "xml_missing")) {
        label <- xml_find_first(credit, "./text()[1]")
        xml_set_text(label, sub("：\\s+$", "：", xml_text(label)))
        xml_remove(xml_find_all(credit, "./a/following-sibling::text()[normalize-space(.)='.']"))
      }
    }

    if (language != "en") {
      # Point to maintained translations, not temporary build inputs.
      for (link in sources) {
        target <- sub("^.*/blob/main/", "", xml_attr(link, "href"))
        translated <- if (target == "vignettes/technical-overview.Rmd") {
          "pkgdown/i18n/steps.txt"
        } else if (target == "NEWS.md") {
          "pkgdown/i18n/news.txt"
        } else if (startsWith(target, "vignettes/") && endsWith(target, ".Rmd")) {
          paste0("pkgdown/i18n/", language, "/", tools::file_path_sans_ext(basename(target)), ".md")
        } else next
        xml_set_attr(link, "href", sub(target, translated, xml_attr(link, "href"), fixed = TRUE))
        badge <- xml_find_first(link, "./code")
        if (identical(xml_text(badge), target)) xml_set_text(badge, translated)
      }
      # Resolve links against their generated location, then route untranslated
      # package pages to the English original. Assets stay inside the locale.
      links <- xml_find_all(document, "//a[@href and not(ancestor::ul[@aria-labelledby='dropdown-language'])]")
      for (link in links) {
        href <- xml_attr(link, "href")
        if (grepl("^(#|[a-zA-Z][a-zA-Z0-9+.-]*:|//)", href)) next
        target <- sub("[?#].*$", "", href)
        suffix <- substring(href, nchar(target) + 1L)
        resolved <- path_norm(path(path_dir(page), target))
        resolved <- sub("^\\./", "", as.character(resolved))
        # The local reference links back to the full English topic explicitly.
        if (startsWith(href, "../../reference/")) {
          xml_set_attr(link, "hreflang", "en")
          next
        }
        if (grepl("\\.html$", resolved) && !resolved %in% translated_pages) {
          xml_set_attr(link, "href", paste0(relative_link(resolved, relative), suffix))
          xml_set_attr(link, "hreflang", "en")
          # Code links are already recognisable API names; label prose links.
          if (length(xml_find_all(link, ".//code | ancestor::code | ancestor::pre")) == 0L &&
              !grepl(labels$english, xml_text(link), fixed = TRUE) &&
              nzchar(trimws(xml_text(link)))) {
            xml_add_child(link, "span", paste0(" (", labels$english, ")"),
                          class = "dsi-english-label")
          }
        }
      }
    }

    items <- xml_find_all(menu, ".//a")
    for (i in seq_along(c("en", "zh", "fr"))) {
      target.language <- c("en", "zh", "fr")[i]
      target.prefix <- if (target.language == "en") "" else paste0(target.language, "/")
      # Untranslated pages retain their English entry; other choices open the
      # selected language's tutorials, with the destination explicit in the menu.
      target.page <- if (page %in% translated_pages || target.language == "en") {
        page
      } else "articles/index.html"
      xml_set_attr(items[[i]], "href", relative_link(paste0(target.prefix, target.page), relative))
      xml_set_attr(items[[i]], "lang", c("en", "zh-CN", "fr")[i])
      xml_set_attr(items[[i]], "hreflang", c("en", "zh-CN", "fr")[i])
      if (target.language == language) xml_set_attr(items[[i]], "aria-current", "true")
      if (!page %in% translated_pages && target.language != "en") {
        xml_set_text(items[[i]], c("", "简体中文 · 教程", "Français · Tutoriels")[i])
      }
    }
    head <- xml_find_first(document, "//head")
    # Keep both brand identities PNG-only, including template-generated links.
    xml_remove(xml_find_all(head, "link[@rel='icon' or @rel='shortcut icon']"))
    xml_add_child(head, "link", rel = "icon", type = "image/png", sizes = "96x96",
                  href = relative_link(paste0(prefix, "favicon-96x96.png"), relative))
    xml_remove(xml_find_all(head, "link[@rel='canonical' or @rel='alternate']"))
    xml_add_child(head, "link", rel = "canonical", href = paste0(base.url, relative))
    if (page %in% translated_pages) {
      for (i in seq_along(c("en", "zh", "fr"))) {
        target.prefix <- c("", "zh/", "fr/")[i]
        xml_add_child(head, "link", rel = "alternate", hreflang = c("en", "zh-CN", "fr")[i],
                      href = paste0(base.url, target.prefix, page))
      }
      xml_add_child(head, "link", rel = "alternate", hreflang = "x-default",
                    href = paste0(base.url, page))
    }
    if (page == "404.html") {
      # Error documents can be served from any URL depth.
      for (item in items) {
        xml_set_attr(item, "href", paste0(base.url, path_norm(path(path_dir(relative), xml_attr(item, "href")))))
      }
      xml_set_attr(xml_find_first(head, "link[@rel='icon']"), "href",
                   paste0(base.url, prefix, "favicon-96x96.png"))
    }
    finish_metadata(document, language, page, relative, base.url)
    code.after <- code.text()
    stopifnot(identical(code.before, code.after))
    write_html(document, file, options = "format")
  }
}

clean_search_index <- function(file) {
  # pkgdown can emit a lone empty path for a section without indexed text.
  entries <- jsonlite::read_json(file)
  empty <- vapply(entries, function(x) identical(x, list(path = list())), logical(1))
  if (!any(empty)) return(invisible(NULL))
  keep <- entries[!empty]
  if (!length(keep)) stop("No searchable entries in ", file)
  jsonlite::write_json(keep, file, auto_unbox = TRUE, null = "null")
  stopifnot(identical(jsonlite::read_json(file), keep))
  invisible(NULL)
}

build_multilingual_site <- function(root = ".", destination = "docs", build.english = TRUE) {
  root <- path_abs(root)
  destination <- path_abs(destination)
  check_translations(root)
  # pkgdown renders extra root Markdown files, including ignored local files.
  # Build from the maintained sources without moving or editing the originals.
  root <- stage_site_source(root)
  # Article subprocesses must use this checkout in all three languages.
  # An installed CRAN release may predate the documented functions.
  withr::local_temp_libpaths()
  site.lib <- .libPaths()[1L]
  withr::local_envvar(c(R_LIBS = paste(.libPaths(), collapse = .Platform$path.sep)))
  utils::install.packages(root, lib = site.lib, repos = NULL, type = "source",
                          dependencies = FALSE, quiet = TRUE)
  expected <- read.dcf(path(root, "DESCRIPTION"), fields = "Version")[1L, 1L]
  stopifnot(as.character(utils::packageVersion("DSIR", lib.loc = site.lib)) == expected)
  file_copy(path(root, "pkgdown/profile-preview.png"), path(root, "man/figures/profile-preview.png"))
  file_copy(path(root, "pkgdown/mcv2-preview.png"), path(root, "man/figures/mcv2-preview.png"))
  # Only the temporary website tree needs the smaller display copy.
  file_copy(path(root, "pkgdown/logo-web.png"), path(root, "man/figures/logo.png"), overwrite = TRUE)
  labels <- read_yaml(path(root, "pkgdown/i18n/navigation.yml"))
  config <- read_yaml(path(root, "_pkgdown.yml"))
  base.url <- config$url
  if (build.english) {
    build_site(root, override = list(destination = destination),
               new_process = FALSE, install = FALSE, preview = FALSE, examples = FALSE)
    finish_language_pages(destination, "en", labels$en, base.url)
  } else {
    stopifnot(file_exists(path(destination, "index.html")))
  }

  for (language in c("zh", "fr")) {
    stage <- tempfile(paste0("dsir-", language, "-"))
    dir_create(stage)
    # A temporary input tree avoids editing the package's English sources.
    for (name in c("DESCRIPTION", "NAMESPACE", "LICENSE", "LICENSE.md", "README.md")) {
      if (file_exists(path(root, name))) file_copy(path(root, name), path(stage, name))
    }
    for (name in c("R", "man", "data", "inst")) dir_copy(path(root, name), path(stage, name))
    dir_create(path(stage, "pkgdown"))
    dir_create(path(stage, "vignettes"))
    file_copy(path(root, "pkgdown/extra.css"), path(stage, "pkgdown/extra.css"))
    dir_copy(path(root, "pkgdown/favicon"), path(stage, "pkgdown/favicon"))
    writeLines(translate_home(root, language), path(stage, "pkgdown/index.md"), useBytes = TRUE)
    for (article in translated_articles) {
      content <- assemble_article(path(root, "pkgdown/i18n", language, paste0(article, ".md")),
                                  article_source(root, article))
      writeLines(content, path(stage, "vignettes", paste0(article, ".Rmd")), useBytes = TRUE)
    }
    local.config <- local_sections(config, root, language)
    local.labels <- labels[[language]]
    local_reference(root, stage, language)
    local_news(root, stage, language)
    local_overview(root, stage, language, local.labels)
    local.config$lang <- local.labels$pkgdown_lang
    local.config$url <- paste0(base.url, language, "/")
    local.config$destination <- path(destination, language)
    local.config$home$title <- local.labels$title
    local.config$home$description <- local.labels$description
    for (key in c("start", "reference", "news", "language", "support")) {
      local.config$navbar$components[[key]]$text <- local.labels[[key]]
    }
    local.config$navbar$components$articles$text <- local.labels$tutorials
    local.config$navbar$components$articles$menu <- lapply(
      config$navbar$components$articles$menu, function(item) {
        if (identical(item$text, "---")) return(item)
        item$text <- if (is.null(item$href)) {
          local.labels$groups[[item$text]]
        } else {
          local.labels$articles[[tools::file_path_sans_ext(basename(item$href))]]
        }
        stopifnot(length(item$text) == 1L)
        item
      })
    local.config$articles <- lapply(config$articles, function(group) {
      group$title <- local.labels$groups[[group$title]]
      group$contents <- basename(group$contents)
      group
    })
    write_yaml(local.config, path(stage, "_pkgdown.yml"))
    render_locale <- function() {
      init_site(stage)
      dir_copy(path(root, "man/figures"), path(destination, language, "reference/figures"), overwrite = TRUE)
      build_home(stage)
      build_reference(stage, examples = FALSE, lazy = FALSE)
      build_news(stage)
      # Localized articles are website inputs without a package vignette index.
      with_options(list(rmarkdown.html_vignette.check_title = FALSE),
                   build_articles(stage, lazy = FALSE))
      build_search(stage)
    }
    if (.Platform$OS.type == "windows") {
      with_envvar(c(LANGUAGE = local.labels$pkgdown_lang), render_locale())
    } else {
      # GNU gettext ignores LANGUAGE under the C message locale. The CI job
      # installs these UTF-8 locales before rendering the translated templates.
      with_envvar(c(LC_ALL = NA, LANG = local.labels$locale,
                    LC_MESSAGES = local.labels$locale, LANGUAGE = local.labels$pkgdown_lang), {
        with_locale(c(LC_MESSAGES = local.labels$locale), render_locale())
      })
    }
    finish_language_pages(destination, language, local.labels, base.url)
  }
  for (language in c("", "zh", "fr")) {
    clean_search_index(path(destination, language, "search.json"))
  }
  build_inventory(root, destination, base.url)
  urls <- unlist(lapply(c("", "zh/", "fr/"), function(prefix) {
    paste0(base.url, prefix, setdiff(translated_pages, "404.html"))
  }))
  map <- xml_new_root("urlset", xmlns = "http://www.sitemaps.org/schemas/sitemap/0.9")
  for (url in urls) xml_add_child(xml_add_child(map, "url"), "loc", url)
  write_xml(map, path(destination, "sitemap.xml"))
  file_create(path(destination, ".nojekyll"))
  validate_site_sources(destination)
  invisible(destination)
}

if (sys.nframe() == 0L) {
  arguments <- commandArgs(trailingOnly = TRUE)
  build_multilingual_site(destination = if (length(arguments)) arguments[[1L]] else "docs")
}
