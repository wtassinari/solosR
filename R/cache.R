# Índice e histórico do cache ---------------------------------------------
#
# Diferente do desastresR (DuckDB), aqui o índice é simples: CSV com um
# registro por arquivo de fonte e um log de atualizações. As tabelas do
# MapBiomas são pequenas (uma por coleção) e não precisam de consultas SQL.

caminho_catalogo <- function(cache_dir) file.path(cache_dir, "catalogo.csv")
caminho_atualizacoes <- function(cache_dir) file.path(cache_dir, "atualizacoes.csv")

CATALOGO_VAZIO <- data.frame(
  fonte_id = character(0), arquivo = character(0), url = character(0),
  n_linhas = integer(0), n_municipios = integer(0),
  ano_inicio = integer(0), ano_fim = integer(0),
  data_atualizacao = as.POSIXct(character(0)), origem = character(0),
  stringsAsFactors = FALSE
)

ler_catalogo <- function(cache_dir) {
  p <- caminho_catalogo(cache_dir)
  if (!file.exists(p)) return(CATALOGO_VAZIO)
  out <- utils::read.csv(p, stringsAsFactors = FALSE, colClasses = c(fonte_id = "character",
                                                                     url = "character"))
  out$data_atualizacao <- as.POSIXct(out$data_atualizacao, tz = "UTC")
  out
}

ler_atualizacoes <- function(cache_dir) {
  p <- caminho_atualizacoes(cache_dir)
  if (!file.exists(p)) {
    return(data.frame(data_atualizacao = as.POSIXct(character(0)), fonte_id = character(0),
                      url = character(0), arquivo = character(0), n_linhas = integer(0),
                      origem = character(0), stringsAsFactors = FALSE))
  }
  out <- utils::read.csv(p, stringsAsFactors = FALSE)
  out$data_atualizacao <- as.POSIXct(out$data_atualizacao, tz = "UTC")
  out
}

gravar_catalogo <- function(cache_dir, fonte_id, arquivo, url, n_linhas,
                            n_municipios = NA_integer_, ano_inicio = NA_integer_,
                            ano_fim = NA_integer_, origem = "download",
                            data_atualizacao = Sys.time()) {
  cat <- ler_catalogo(cache_dir)
  cat <- cat[cat$fonte_id != fonte_id, , drop = FALSE]
  novo <- data.frame(
    fonte_id = fonte_id, arquivo = arquivo, url = url,
    n_linhas = as.integer(n_linhas), n_municipios = as.integer(n_municipios),
    ano_inicio = as.integer(ano_inicio), ano_fim = as.integer(ano_fim),
    data_atualizacao = as.POSIXct(data_atualizacao), origem = origem,
    stringsAsFactors = FALSE
  )
  utils::write.csv(rbind(cat, novo), caminho_catalogo(cache_dir), row.names = FALSE)
  invisible(TRUE)
}

registrar_atualizacao <- function(cache_dir, fonte_id, url, arquivo, n_linhas,
                                  origem = "download", data_atualizacao = Sys.time()) {
  log <- ler_atualizacoes(cache_dir)
  novo <- data.frame(
    data_atualizacao = as.POSIXct(data_atualizacao), fonte_id = fonte_id,
    url = url %||% NA_character_, arquivo = arquivo, n_linhas = as.integer(n_linhas),
    origem = origem, stringsAsFactors = FALSE
  )
  utils::write.csv(rbind(log, novo), caminho_atualizacoes(cache_dir), row.names = FALSE)
  invisible(TRUE)
}

# Caminho local do arquivo bruto de uma fonte.
caminho_bruto <- function(cache_dir, f) {
  nome <- sub("[?#].*$", "", basename(f$url))
  if (f$tipo == "drive") nome <- paste0(f$id, "_drive.bin")
  file.path(cache_dir, "brutos", f$id, nome)
}

caminho_planilha <- function(cache_dir, f) {
  file.path(cache_dir, "planilhas", f$id)
}
