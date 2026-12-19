# Compact local editions share usage, examples and aliases with the package.
translations <- function(root, file) {
  values <- read.delim(file.path(root, "pkgdown/i18n", paste0(file, ".txt")),
    sep = "|", quote = "", comment.char = "", colClasses = "character",
    check.names = FALSE, fileEncoding = "UTF-8", fill = FALSE)
  stopifnot(!anyDuplicated(values$id), !anyNA(values), all(nzchar(as.matrix(values))))
  values
}

local_reference <- function(root, stage, language) {
  topics <- translations(root, "topics")
  args <- translations(root, "arguments")
  guide <- read_utf8(path(root, "pkgdown/i18n", language, "function-guide.md"))
  guide <- grep("^\\| \x60[a-z0-9_.]+\\(\\)\x60 \\|", guide, value = TRUE)
  ids <- sub("^\\| \x60([^()]+).*", "\\1", guide)
  guide <- sub("^.*?\\| \x60[^|]+\\| (.*) \\|$", "\\1", guide)
  guide <- gsub("\\[([^]]+)\\]\\([^)]+\\)", "\\1", guide)
  guide <- gsub("\x60([^\x60]+)\x60", "\\\\code{\\1}", guide)
  guide <- gsub("%", "\\%", guide, fixed = TRUE)
  names(guide) <- ids
  stopifnot(setequal(topics$id, tools::file_path_sans_ext(list.files(path(root, "man"), pattern = "\\.Rd$"))))
  for (i in seq_len(nrow(topics))) {
    id <- topics$id[i]
    file <- path(root, "man", paste0(id, ".Rd"))
    rd <- tools::parse_Rd(file, encoding = "UTF-8")
    lines <- read_utf8(file)
    tag <- function(x) attr(x, "Rd_tag")
    select <- function(tags) Filter(function(x) tag(x) %in% paste0("\\", tags), rd)
    original <- function(tags) unlist(lapply(select(tags), function(x) {
      loc <- as.integer(attr(x, "srcref"))
      lines[loc[1]:loc[3]]
    }))
    key <- switch(id, plot.dsir_data = "plot", scale_dsi_col = "scale_x_dsi_col", id)
    value <- topics[[paste0("value_", language)]][i]
    description <- if (key %in% ids) guide[[key]] else value
    out <- c(original(c("docType", "name", "alias")),
      paste0("\\title{", topics[[language]][i], "}"),
      paste0("\\description{", description, "}"), original("usage"))
    for (section in select("arguments")) {
      params <- Filter(function(x) identical(tag(x), "\\item"), section)
      items <- vapply(params, function(x) {
        param <- paste(unlist(x[[1]]), collapse = "")
        index <- match(c(paste0(id, ".", param), param), args$id)
        j <- index[!is.na(index)][1]
        if (is.na(j)) stop("Missing argument translation for ", id, " / ", param)
        paste0("\\item{", param, "}{", args[[language]][j], "}")
      }, character(1))
      out <- c(out, "\\arguments{", items, "}")
    }
    if (length(select("value"))) out <- c(out, paste0("\\value{", value, "}"))
    urls <- original("source")
    urls <- regmatches(urls, gregexpr("\\\\url\\{[^}]+\\}", urls))
    if (length(unlist(urls))) out <- c(out, "\\source{", unlist(urls), "}")
    more <- if (language == "zh") "完整英文参考" else "Référence complète en anglais"
    out <- c(out, paste0("\\seealso{\\href{../../reference/", id, ".html}{", more, "}}"),
             original(c("examples", "keyword", "concept")))
    writeLines(out, path(stage, "man", paste0(id, ".Rd")), useBytes = TRUE)
  }
}

local_news <- function(root, stage, language) {
  news <- translations(root, "news")
  headings <- grep("^# DSIR [0-9]", read_utf8(path(root, "NEWS.md")), value = TRUE)
  stopifnot(identical(news$id, sub("^# DSIR ([^ ]+).*", "\\1", headings)))
  writeLines(as.vector(rbind(headings, "", paste0("* ", news[[language]]), "")),
             path(stage, "NEWS.md"), useBytes = TRUE)
}

local_overview <- function(root, stage, language, labels) {
  steps <- translations(root, "steps")
  sections <- translations(root, "overview")
  chunks <- extract_chunks(path(root, "README.md"))
  stopifnot(identical(steps$id, as.character(seq_along(chunks))))
  text <- c("---", paste0("title: ", labels$overview), paste0("description: ", labels$summary),
            "output: rmarkdown::html_document", "---", "")
  for (i in seq_along(chunks)) {
    j <- match(steps$id[i], sections$id)
    if (!is.na(j)) text <- c(text, paste0("## ", sections[[language]][j]), "")
    text <- c(text, steps[[language]][i], "", chunks[[i]], "")
  }
  notes <- translations(root, "overview-notes")
  text <- c(text, unlist(lapply(notes[[language]], function(line) c(line, ""))))
  writeLines(text, path(stage, "vignettes/technical-overview.Rmd"), useBytes = TRUE)
}

local_sections <- function(config, root, language) {
  sections <- translations(root, "sections")
  for (i in seq_along(config$reference)) {
    key <- config$reference[[i]]$title
    j <- match(key, sections$id)
    if (is.na(j)) stop("Untranslated reference section: ", key)
    config$reference[[i]]$title <- sections[[language]][j]
    config$reference[[i]]$desc <- sections[[paste0("desc_", language)]][j]
  }
  config
}
