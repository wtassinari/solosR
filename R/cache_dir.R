# Diretório de cache ------------------------------------------------------

#' Diretório de cache do solosR
#'
#' Os arquivos brutos do MapBiomas (xlsx/xlsm) e as áreas municipais de
#' referência do `geobr` ficam em um diretório local. Por padrão,
#' `tools::R_user_dir("solosR", which = "cache")`; isso pode ser alterado com
#' a opção `solosR.cache_dir` ou com o argumento `cache_dir` das funções.
#'
#' Estrutura criada:
#'
#' - `brutos/<fonte_id>/`: arquivo original baixado do MapBiomas;
#' - `planilhas/<fonte_id>/`: xlsx/xlsm extraído (quando a fonte é zip);
#' - `parquet/`: saídas com `formato = "arrow"`;
#' - `area_municipal/`: áreas municipais do geobr em EPSG:5880;
#' - `catalogo.csv` e `atualizacoes.csv`: índice e histórico de atualizações.
#'
#' @param cache_dir Caminho. `NULL` usa a opção `solosR.cache_dir` ou o
#'   padrão.
#' @return Caminho do diretório (criado se não existir), como texto.
#' @export
#' @examples
#' d <- diretorio_cache_solos(tempdir())
#' basename(d)
diretorio_cache_solos <- function(cache_dir = NULL) {
  if (is.null(cache_dir)) cache_dir <- getOption("solosR.cache_dir", NULL)
  if (is.null(cache_dir)) {
    cache_dir <- tryCatch(tools::R_user_dir("solosR", which = "cache"),
                          error = function(e) file.path(path.expand("~"), ".solosR"))
  }
  cache_dir <- normalizePath(cache_dir, mustWork = FALSE)
  for (sub in c("brutos", "planilhas", "parquet", "area_municipal")) {
    dir.create(file.path(cache_dir, sub), recursive = TRUE, showWarnings = FALSE)
  }
  cache_dir
}

#' Limpa o cache local do solosR
#'
#' Apaga os arquivos baixados, as planilhas extraídas, as áreas municipais
#' salvas e o histórico de atualizações. Na próxima chamada, tudo é baixado
#' de novo.
#'
#' @param cache_dir Diretório de cache (veja [diretorio_cache_solos()]).
#' @param confirmar Pede confirmação antes de apagar (padrão `TRUE` em
#'   sessões interativas).
#' @return Invisivelmente `TRUE`.
#' @export
#' @examples
#' limpar_cache_solos(tempfile("cache_solosR"), confirmar = FALSE)
limpar_cache_solos <- function(cache_dir = NULL, confirmar = interactive()) {
  cache_dir <- diretorio_cache_solos(cache_dir)
  if (confirmar) {
    r <- utils::askYesNo(sprintf("Apagar todo o cache do solosR em %s?", cache_dir))
    if (!isTRUE(r)) {
      info("Cache n\u00e3o foi apagado.")
      return(invisible(FALSE))
    }
  }
  arq <- list.files(cache_dir, recursive = TRUE, full.names = TRUE, all.files = TRUE,
                    no.. = TRUE)
  unlink(arq, recursive = TRUE, force = TRUE)
  info("Cache apagado: ", cache_dir)
  invisible(TRUE)
}
