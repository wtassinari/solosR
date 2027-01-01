# Área total do município (referência para o percentual) ------------------
#
# Segue o fluxo usado com o datazoom.amazonia + geobr:
#   geobr::read_municipality(code_muni = uf, year = ano) |>
#     sf::st_transform(5880) |>                      # Albers equal-area Brasil
#     sf::st_area() / 1e6                            # km2
#   area_total_ha = area_km2 * 100
#
# A malha do IBGE (geobr) muda com o tempo (fusões/emancipações). Para
# séries longas, informe `ano_malha` (padrão: ano do dado, limitado ao
# período disponível no geobr, 1970-2022/2024 conforme a versão).

EPSG_AREAS_IGUAIS <- 5880L

# Função usada para obter a malha. Pode ser trocada pela opção
# `solosR.funcao_area` (função(uf, ano) que devolve data.frame ou sf com
# cod_municipio, municipio, uf, area_total_ha) — usada nos testes.
funcao_area_padrao <- function(uf, ano_malha = NULL, geometria = FALSE) {
  rlang::check_installed(c("geobr", "sf"), reason = "para obter a malha municipal do IBGE.")
  # anos disponíveis na malha do IBGE (geobr); o ano pedido é arredondado
  # para o mais recente disponível até ele (ex.: 1985 -> 1980, 2025 -> 2024).
  anos_geobr <- c(1872L, 1900L, 1911L, 1920L, 1933L, 1940L, 1950L, 1960L, 1970L,
                  1980L, 1991L, 2000L, 2001L, 2005L, 2007L, 2010L, 2013:2024)
  a <- max(anos_geobr)  # sem ano: malha mais recente do IBGE
  if (!is.null(ano_malha) && !is.na(ano_malha)) {
    cand <- anos_geobr[anos_geobr <= as.integer(ano_malha)]
    a <- if (length(cand)) max(cand) else anos_geobr[1]
  }
  malha <- geobr::read_municipality(code_muni = uf, year = a, showProgress = FALSE)
  malha <- sf::st_transform(malha, EPSG_AREAS_IGUAIS)
  area_km2 <- as.numeric(sf::st_area(malha)) / 1e6
  out <- data.frame(
    cod_municipio = as.character(malha$code_muni),
    municipio = as.character(malha$name_muni),
    uf = as.character(malha$abbrev_state),
    ano_malha = if (length(malha$year)) as.integer(malha$year[1]) else NA_integer_,
    area_km2 = area_km2,
    area_total_ha = area_km2 * 100,
    stringsAsFactors = FALSE
  )
  if (isTRUE(geometria)) out$geometria <- malha$geom
  out
}

#' Área total do município em hectares (EPSG:5880)
#'
#' Obtém a malha municipal do IBGE pelo [geobr](https://github.com/ipeaGDS/geobr),
#' reprojeta para o sistema equal-area do Brasil (EPSG:5880), calcula a área
#' em km² e converte para hectares (`area_km2 * 100`). O resultado é usado
#' como denominador em [calcular_percentual_municipal()] e fica em cache
#' local (`area_municipal/`).
#'
#' @param uf Sigla, nome ou código da UF.
#' @param ano Ano do dado; usado para escolher a malha (`ano_malha`) quando
#'   `ano_malha` não é informado.
#' @param ano_malha Ano da malha do IBGE. `NULL` usa `ano` (limitado a
#'   1970-2022; acima disso, o geobr devolve a malha de 2022).
#' @param geometria Se `TRUE`, devolve também a geometria (`sf`, EPSG:5880).
#' @param cache_dir Diretório de cache.
#' @param usar_cache Se `FALSE`, busca a malha de novo.
#' @return `tibble` com `cod_municipio`, `municipio`, `uf`, `ano_malha`,
#'   `area_km2`, `area_total_ha` (e `geometria`, se pedido).
#' @export
#' @examples
#' \donttest{
#' if (requireNamespace("geobr", quietly = TRUE)) {
#'   area_municipal_solos("RJ", ano = 2020)
#' }
#' }
area_municipal_solos <- function(uf, ano = NULL, ano_malha = NULL, geometria = FALSE,
                                 cache_dir = NULL, usar_cache = TRUE) {
  ufs <- unique(normalizar_uf(uf))
  if (length(ufs) == 0) erro("solosR_uf_invalida", "Informe ao menos uma UF.")
  out <- lapply(ufs, function(u) {
    a <- ano_malha %||% ano
    obter_area_municipal(u, ano_malha = a, cache_dir = cache_dir,
                         usar_cache = usar_cache, geometria = geometria)
  })
  res <- do.call(rbind, lapply(out, sf::st_drop_geometry))
  if (isTRUE(geometria)) res <- sf::st_sf(res, sf_column_name = "geometria")
  tibble::as_tibble(res)
}

# Busca (e guarda em cache) a área municipal de uma UF.
obter_area_municipal <- function(uf, ano_malha = NULL, cache_dir = NULL,
                                 usar_cache = TRUE, geometria = FALSE) {
  cache_dir <- diretorio_cache_solos(cache_dir)
  fun <- getOption("solosR.funcao_area", funcao_area_padrao)
  if (identical(fun, funcao_area_padrao)) {
    arq <- file.path(cache_dir, "area_municipal",
                     sprintf("%s_%s.rds", uf, ano_malha %||% "padrao"))
    if (isTRUE(usar_cache) && file.exists(arq)) {
      a <- readRDS(arq)
    } else {
      a <- fun(uf, ano_malha = ano_malha, geometria = FALSE)
      saveRDS(a, arq)
    }
  } else {
    # fun\u00e7\u00e3o injetada (testes): sem cache e sem geometria garantida
    a <- fun(uf, ano_malha = ano_malha, geometria = geometria)
  }
  if (!all(c("cod_municipio", "area_total_ha") %in% names(a))) {
    erro("solosR_interno", "A fun\u00e7\u00e3o de \u00e1rea deve devolver `cod_municipio` e `area_total_ha`.")
  }
  if (inherits(a, "sf") && !isTRUE(geometria)) a <- sf::st_drop_geometry(a)
  a
}
