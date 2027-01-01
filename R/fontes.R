# Download dos arquivos, Google Drive, zip e verificação de fontes --------

URL_STATISTICAS_MAPBIOMAS <- "https://brasil.mapbiomas.org/downloads/estatisticas/"
URL_GEE_ASSETS_MAPBIOMAS <- "https://brasil.mapbiomas.org/downloads/assets-no-google-earth-engine/"

user_agent_solosR <- function() {
  paste0("solosR/",
         tryCatch(as.character(utils::packageVersion("solosR")), error = function(e) "0.1.0"),
         " (R package; https://github.com/wtassinari/solosR)")
}

eh_zip <- function(arq) {
  if (!file.exists(arq)) return(FALSE)
  b <- readBin(arq, "raw", n = 4)
  identical(b, as.raw(c(0x50, 0x4b, 0x03, 0x04)))
}

# Um xlsx/xlsm também \u00e9 um zip (OOXML); ele tem [Content_Types].xml
# e xl/workbook.xml. Um zip de planilhas do MapBiomas n\u00e3o tem.
eh_planilha <- function(arq) {
  if (!eh_zip(arq)) return(FALSE)
  nomes <- tryCatch(utils::unzip(arq, list = TRUE)$Name, error = function(e) character())
  "[Content_Types].xml" %in% nomes && "xl/workbook.xml" %in% nomes
}

# Download HTTP com nova tentativa e progresso simples.
baixar_url <- function(url, destino, tentativas = 3L, tempo_limite = 3600,
                       verbose = TRUE) {
  dir.create(dirname(destino), recursive = TRUE, showWarnings = FALSE)
  ultimo <- NULL
  for (i in seq_len(tentativas)) {
    ok <- tryCatch({
      req <- httr2::request(url) |>
        httr2::req_user_agent(user_agent_solosR()) |>
        httr2::req_timeout(tempo_limite) |>
        httr2::req_retry(max_tries = 2, backoff = ~ 2)
      resp <- httr2::req_perform(req, path = destino)
      httr2::resp_status(resp) < 400
    }, error = function(e) {
      ultimo <<- conditionMessage(e)
      FALSE
    })
    if (ok && file.exists(destino) && file.size(destino) > 0) return(invisible(destino))
    if (verbose && i < tentativas) {
      info("Falha no download (tentativa ", i, "): ", ultimo %||% "resposta vazia. Nova tentativa...")
    }
  }
  unlink(destino)
  erro("solosR_download", c(
    paste0("N\u00e3o foi poss\u00edvel baixar {.url ", url, "}."),
    "i" = "Verifique a conex\u00e3o ou baixe o arquivo manualmente e passe em `arquivos =`.",
    "i" = paste0("Detalhe t\u00e9cnico: ", ultimo %||% "resposta HTTP vazia")))
}

# Extrai campos ocultos de um formulário HTML (usado no Google Drive).
ler_formulario <- function(html) {
  m <- regmatches(html, regexpr("<form[^>]*>.*</form>", html, perl = TRUE))
  if (!length(m)) return(NULL)
  acao <- sub("^.*action=\"([^\"]+)\".*$", "\\1", m)
  acao <- gsub("&amp;", "&", acao)
  campos <- regmatches(m, gregexpr("name=\"[^\"]+\" value=\"[^\"]*\"", m))[[1]]
  nomes <- sub("^name=\"([^\"]+)\".*$", "\\1", campos)
  vals <- sub("^.*value=\"([^\"]*)\"$", "\\1", campos)
  list(acao = acao, params = stats::setNames(as.list(gsub("&amp;", "&", vals)), nomes))
}

# Baixa um arquivo público do Google Drive, tratando a tela
# "N\u00e3o foi poss\u00edvel verificar o arquivo" (formulário com confirm token).
baixar_drive <- function(url, destino, tempo_limite = 3600) {
  id <- sub("^.*[?&]id=([^&]+).*$", "\\1", url)
  if (is.na(id) || identical(id, url)) {
    erro("solosR_fonte", paste0("URL do Google Drive sem `id=`: ", url))
  }
  dir.create(dirname(destino), recursive = TRUE, showWarnings = FALSE)
  cookies <- tempfile(fileext = ".txt")
  on.exit(unlink(cookies), add = TRUE)
  dl <- paste0("https://drive.usercontent.google.com/download?id=", id, "&export=download&confirm=t")
  req <- httr2::request(dl) |>
    httr2::req_user_agent(user_agent_solosR()) |>
    httr2::req_timeout(tempo_limite) |>
    httr2::req_cookie_preserve(cookies)
  resp <- tryCatch(httr2::req_perform(req),
                   error = function(e) erro("solosR_download", paste0(
                     "Falha ao acessar o Google Drive: ", conditionMessage(e))))
  tipo <- httr2::resp_header(resp, "content-type") %||% ""
  if (!grepl("text/html", tipo)) {
    writeBin(httr2::resp_body_raw(resp), destino)
  } else {
    form <- ler_formulario(httr2::resp_body_string(resp))
    if (is.null(form)) {
      erro("solosR_download", paste0(
        "O Google Drive n\u00e3o devolveu o arquivo (talvez o link precise de login ou ",
        "tenha sido removido). Baixe manualmente e use `arquivos =`."))
    }
    req2 <- httr2::request(form$acao) |>
      httr2::req_user_agent(user_agent_solosR()) |>
      httr2::req_timeout(tempo_limite) |>
      httr2::req_cookie_preserve(cookies)
    req2 <- httr2::req_url_query(req2, !!!form$params)
    resp2 <- tryCatch(httr2::req_perform(req2, path = destino),
                      error = function(e) erro("solosR_download", paste0(
                        "Falha ao baixar do Google Drive: ", conditionMessage(e))))
    if (httr2::resp_status(resp2) >= 400 || file.size(destino) < 1000) {
      unlink(destino)
      erro("solosR_download", "O Google Drive recusou a confirma\u00e7\u00e3o do download. Use `arquivos =`.")
    }
  }
  invisible(destino)
}

# Baixa o arquivo bruto de uma fonte (usa o cache quando j\u00e1 existe).
obter_bruto <- function(f, cache_dir, sobrescrever = FALSE, usar_cache = TRUE,
                        verbose = TRUE) {
  if (f$tipo == "gee") {
    erro("solosR_nao_tabular", paste0(
      "`", f$variavel, "` (status ", f$status, ") n\u00e3o tem tabela municipal do MapBiomas.",
      "\nRota: ", f$rota,
      "\nVeja listar_variaveis_solos(tema = \"", f$tema, "\")."))
  }
  destino <- caminho_bruto(cache_dir, f)
  if (isTRUE(usar_cache) && file.exists(destino) && !isTRUE(sobrescrever)) {
    if (isTRUE(verbose)) info("Arquivo no cache: ", basename(destino), " (",
                              fmt_bytes(file.size(destino)), ")")
    return(destino)
  }
  if (is.null(f$url) || is.na(f$url)) {
    erro("solosR_fonte", paste0("A fonte `", f$id, "` n\u00e3o tem URL cadastrada."))
  }
  tam <- tamanho_remoto(f$url)
  if (isTRUE(verbose)) info("Baixando ", basename(destino), " (", fmt_bytes(tam), ") de ",
                            host_de(f$url), " ...")
  t0 <- Sys.time()
  tmp <- paste0(destino, ".part")
  if (f$tipo == "drive") {
    baixar_drive(f$url, tmp)
  } else {
    baixar_url(f$url, tmp, verbose = verbose)
  }
  file.rename(tmp, destino)
  if (isTRUE(verbose)) {
    seg <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
    info("Download conclu\u00eddo: ", fmt_bytes(file.size(destino)), " em ",
         fmt_num(seg, 1), " s -> ", basename(destino))
  }
  destino
}

# Baixa vários arquivos ao mesmo tempo (download paralelo via libcurl).
# Usado por baixar_solos() quando mais de uma tabela ainda n\u00e3o est\u00e1 no
# cache. Arquivos com falha s\u00e3o apagados e baixados de novo, um a um,
# com nova tentativa em obter_bruto().
baixar_varios <- function(tab, cache_dir, sobrescrever = FALSE, usar_cache = TRUE,
                          verbose = TRUE, max_ativo = 4L) {
  sel <- tab$tipo %in% c("url", "xlsx", "http") & !is.na(tab$url)
  if (!any(sel)) return(invisible(NULL))
  tab <- tab[sel, , drop = FALSE]
  dest <- vapply(seq_len(nrow(tab)), function(i) caminho_bruto(cache_dir, tab[i, ]),
                 character(1))
  falta <- !(isTRUE(usar_cache) & !isTRUE(sobrescrever) & file.exists(dest))
  tab <- tab[falta, , drop = FALSE]; dest <- dest[falta]
  if (!nrow(tab)) return(invisible(NULL))
  reqs <- lapply(tab$url, function(u) {
    httr2::request(u) |>
      httr2::req_user_agent(user_agent_solosR()) |>
      httr2::req_timeout(3600)
  })
  if (isTRUE(verbose)) {
    info("Baixando ", nrow(tab), " arquivo(s) em paralelo: ", paste(tab$id, collapse = ", "))
  }
  t0 <- Sys.time()
  ok <- tryCatch({
    resp <- suppressMessages(httr2::req_perform_parallel(reqs, paths = dest,
                                                         on_error = "continue",
                                                         max_active = max_ativo,
                                                         progress = FALSE))
    vapply(resp, function(r) !inherits(r, "error") && httr2::resp_status(r) < 400 &&
             file.exists(r$body) && file.size(r$body) > 0, logical(1))
  }, error = function(e) rep(FALSE, nrow(tab)))
  if (any(!ok)) unlink(dest[!ok])
  if (isTRUE(verbose)) {
    bytes <- sum(file.size(dest[ok]))
    seg <- as.numeric(Sys.time() - t0, units = "secs")
    info("Downloads conclu\u00eddos: ", sum(ok), "/", nrow(tab), " arquivo(s), ",
         fmt_bytes(bytes), " em ", fmt_num(seg, 1), " s (",
         fmt_bytes(bytes / max(seg, 1e-3)), "/s)")
    if (any(!ok)) info("Falhou: ", paste(tab$id[!ok], collapse = ", "),
                       " \u2014 tentando de novo, um a um.")
  }
  invisible(ok)
}

# Tamanho do arquivo remoto (HEAD; NA se indispon\u00edvel).
tamanho_remoto <- function(url, tempo = 20) {
  tryCatch({
    h <- httr2::request(url) |>
      httr2::req_user_agent(user_agent_solosR()) |>
      httr2::req_method("HEAD") |>
      httr2::req_timeout(tempo) |>
      httr2::req_perform()
    as.numeric(httr2::resp_header(h, "content-length"))
  }, error = function(e) NA_real_)
}

# Dom\u00ednio da URL, para a mensagem de download.
host_de <- function(url) {
  h <- tryCatch(httr2::url_parse(url)$hostname, error = function(e) NA_character_)
  if (is.null(h) || is.na(h)) url else h
}

# Extrai o xlsx/xlsm que cont\u00e9m as estat\u00edsticas municipais.
# Aceita: xlsx direto; zip do site com v\u00e1rios xlsm (escolhe pelo
# `padrao_arquivo`); zip do Google Drive com um xlsx dentro.
obter_planilha <- function(f, cache_dir, sobrescrever = FALSE, usar_cache = TRUE,
                           arquivo = NULL, verbose = TRUE) {
  if (!is.null(arquivo) && !is.na(arquivo)) {
    if (!file.exists(arquivo)) erro("solosR_arquivo", paste0("Arquivo n\u00e3o encontrado: ", arquivo))
    return(list(planilha = arquivo, bruto = NA_character_))
  }
  bruto <- obter_bruto(f, cache_dir, sobrescrever, usar_cache, verbose)
  extrair_planilha(bruto, f, cache_dir, sobrescrever, verbose)
}

extrair_planilha <- function(bruto, f, cache_dir, sobrescrever = FALSE, verbose = TRUE) {
  if (!eh_zip(bruto) || eh_planilha(bruto)) {
    return(list(planilha = bruto, bruto = bruto))
  }
  destino_dir <- caminho_planilha(cache_dir, f)
  conteudo <- utils::unzip(bruto, list = TRUE)
  dir.create(destino_dir, recursive = TRUE, showWarnings = FALSE)
  eh_xlsx <- grepl("\\.(xlsx|xlsm)$", conteudo$Name, ignore.case = TRUE)
  if (!any(eh_xlsx)) {
    erro("solosR_formato", paste0("O zip de `", f$id, "` n\u00e3o cont\u00e9m xlsx/xlsm."))
  }
  sel <- conteudo$Name[eh_xlsx]
  if (length(sel) == 1 && any(!eh_xlsx)) {
    # zip do Drive: um \u00fanico xlsx (que pode ser outro zip aninhado)
    utils::unzip(bruto, files = sel, exdir = destino_dir)
    interno <- file.path(destino_dir, basename(sel))
    if (eh_zip(interno) && !eh_planilha(interno)) {
      return(extrair_planilha(interno, f, cache_dir, sobrescrever, verbose))
    }
    return(list(planilha = interno, bruto = bruto))
  }
  if (!is.null(f$padrao_arquivo) && !is.na(f$padrao_arquivo)) {
    alvo <- sel[grepl(f$padrao_arquivo, sel)]
    if (length(alvo) == 0) {
      erro("solosR_formato", paste0("Nenhum arquivo do zip de `", f$id,
                                    "` casa com `", f$padrao_arquivo, "`."))
    }
    alvo <- alvo[1]
  } else {
    alvo <- sel[1]
  }
  saida <- file.path(destino_dir, basename(alvo))
  if (isTRUE(sobrescrever) || !file.exists(saida)) {
    if (isTRUE(verbose)) info("Descompactando ", basename(bruto), " -> ", basename(alvo), " (",
                              paste(utils::head(sel, 5), collapse = ", "), ") ...")
    utils::unzip(bruto, files = alvo, exdir = destino_dir)
  }
  list(planilha = saida, bruto = bruto)
}

#' Verifica o acesso às fontes do MapBiomas
#'
#' Faz uma requisição leve (HEAD) a cada tabela do catálogo e informa se o
#' arquivo está acessível a partir deste computador. As fontes raster
#' (Google Earth Engine) aparecem como `"nao_tabular"`, com a rota de acesso.
#'
#' @param fonte Ids ou aliases (veja [listar_variaveis_solos()]). `NULL`
#'   verifica todas as fontes tabulares.
#' @return `tibble` com `fonte_id`, `variavel`, `url`, `status_http`,
#'   `situacao` e `mensagem`.
#' @export
#' @examples
#' \donttest{
#' verificar_fontes_solos()
#' }
verificar_fontes_solos <- function(fonte = NULL) {
  cat <- if (is.null(fonte)) catalogo_fontes() else resolver_variavel(fonte = fonte)
  linhas <- lapply(seq_len(nrow(cat)), function(i) {
    f <- cat[i, ]
    if (f$tipo == "gee") {
      return(tibble::tibble(fonte_id = f$id, variavel = f$variavel, url = NA_character_,
                            status_http = NA_integer_, situacao = "nao_tabular",
                            mensagem = f$rota))
    }
    st <- tryCatch({
      r <- httr2::req_perform(httr2::req_method(httr2::request(f$url), "HEAD") |>
                                httr2::req_user_agent(user_agent_solosR()) |>
                                httr2::req_timeout(30) |>
                                httr2::req_error(is_error = function(resp) FALSE))
      httr2::resp_status(r)
    }, error = function(e) NA_integer_)
    sit <- if (is.na(st)) "sem_conexao" else if (st < 400) "acessivel" else
      if (st == 404) "url_inexistente" else "indisponivel"
    msg <- switch(sit,
      acessivel = "Arquivo dispon\u00edvel.",
      sem_conexao = "Sem conex\u00e3o (ou TLS bloqueado). Use `arquivos =`.",
      url_inexistente = "URL n\u00e3o existe mais: o MapBiomas pode ter republicado o arquivo.",
      indisponivel = "Servidor recusou a requisi\u00e7\u00e3o.")
    tibble::tibble(fonte_id = f$id, variavel = f$variavel, url = f$url,
                   status_http = st, situacao = sit, mensagem = msg)
  })
  do.call(rbind, linhas)
}
