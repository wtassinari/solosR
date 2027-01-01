# Resumo municipal: uma linha por município ------------------------------

#' Resumo municipal em uma linha (área mapeada, área total e percentual)
#'
#' A tabela de [baixar_solos()] tem **uma linha por município e por
#' classe**: a cobertura 30 m do MapBiomas segue a árvore de classificação
#' em até quatro níveis (ex.: Farming > Agriculture > Temporary Crop >
#' Soja), e cada classe ganha a sua linha. No Rio de Janeiro em 2020 isso
#' dá 1.093 linhas para 92 municípios (de 6 a 18 classes por município,
#' porque nem toda classe existe em todo município).
#'
#' `resumir_solos()` soma todas as classes e devolve **uma linha por
#' município (e ano)**, com:
#'
#' * `area_total_ha`: área total do município (IBGE/geobr, EPSG:5880);
#' * `area_classes_ha`: soma de todas as classes da tabela. Para a
#'   cobertura 30 m, é a **área que o MapBiomas mapeou** no município (a
#'   máscara do MapBiomas deixa de fora oceanos e algumas áreas fora do
#'   território considerado);
#' * `pct_area_classes`: percentual da área do município que a tabela
#'   cobre (100 * `area_classes_ha` / `area_total_ha`);
#' * `area_restante_ha` e `pct_area_restante`: o que não entra na tabela
#'   (`area_total_ha - area_classes_ha`; `NA` se a soma passar da área do
#'   município);
#' * `n_classes` (classes com área maior que zero) e `n_classes_total`;
#' * `auditoria` (`"ok"` se a soma fica a até `tolerancia`% da área do
#'   município).
#'
#' A soma das classes é feita no nível mais detalhado disponível. Não
#' some a tabela de `baixar_solos()` na mão sem cuidado: se você filtrar
#' por `class_level_1` e depois somar, a conta continua certa; o erro
#' clássico é somar linhas de níveis diferentes duas vezes, o que não
#' acontece aqui.
#'
#' @param dados Saída de [baixar_solos()] (ou de
#'   [calcular_percentual_municipal()]).
#' @param ano Ano(s) desejado(s). `NULL` = todos.
#' @param periodo Recorte temporal (alias de `ano`): `2020`, `2015:2020`
#'   ou `c(2015, 2020)`.
#' @param uf,cod_municipio,municipio Recorte, como em [baixar_solos()].
#'   Nomes com ou sem acento; aceita códigos IBGE.
#' @param ano_malha Ano da malha do IBGE (opcional; `NULL` = mais recente
#'   disponível no geobr).
#' @param tolerancia Tolerância (em %) para `auditoria = "ok"`.
#' @param cache_dir,usar_cache,verbose Como em
#'   [calcular_percentual_municipal()]. `verbose = FALSE` silencia tudo.
#' @return `tibble` com `tema`, `variavel`, `cod_municipio`, `municipio`,
#'   `uf`, `ano`, `area_total_ha`, `area_classes_ha`, `pct_area_classes`,
#'   `area_restante_ha`, `pct_area_restante`, `n_classes`,
#'   `n_classes_total`, `auditoria` e `situacao`.
#' @seealso [baixar_solos()], [calcular_percentual_municipal()],
#'   [calcular_percentual_grupo()].
#' @export
#' @examples
#' \donttest{
#' rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
#'                    verbose = FALSE)
#' nrow(rj)                       # 1.093 linhas (92 municípios x classes)
#' r <- resumir_solos(rj)         # 92 linhas: 1 por município
#' nrow(r)
#' subset(r, pct_area_classes < 98)   # municípios com áreas fora da máscara
#' }
resumir_solos <- function(dados, ano = NULL, periodo = NULL, uf = NULL, cod_municipio = NULL,
                          municipio = NULL, ano_malha = NULL, tolerancia = 2,
                          cache_dir = NULL, usar_cache = TRUE, verbose = TRUE) {
  respeitar_verbose(verbose)
  if (!is.data.frame(dados)) {
    erro("solosR_arg", "`dados` deve ser um data.frame (use baixar_solos()).")
  }
  if (!"valor_ha" %in% names(dados) && !"area_ha" %in% names(dados)) {
    erro("solosR_schema", "`dados` precisa da coluna `valor_ha` (sa\u00edda de baixar_solos()).")
  }
  etapa(1, 3, NULL, "somando as classes por munic\u00edpio (", fmt_num(nrow(dados), 0),
        " linhas)")
  ano <- ano %||% periodo
  recorte <- resolver_recorte(cod_municipio, municipio, uf = uf)
  d <- filtrar_dados(dados, ano = ano, uf = uf, recorte = recorte)
  if (nrow(d) == 0) {
    aviso("Nenhuma linha ap\u00f3s os filtros (`ano`, `uf`, `cod_municipio`, `municipio`).",
          class = "solosR_vazio")
    return(resumo_vazio())
  }
  d$valor_ha[is.na(d$valor_ha)] <- 0

  # chave do município/ano (e da tabela de origem, se houver várias)
  g <- c("cod_municipio", "ano", intersect(c("tema", "variavel"), names(d)))
  soma <- agregar_soma(d, g)
  names(soma)[names(soma) == "area_ha"] <- "area_classes_ha"
  pos <- d$valor_ha > 0
  by <- stats::setNames(lapply(g, function(v) d[[v]]), g)
  by_pos <- stats::setNames(lapply(g, function(v) d[[v]][pos]), g)
  ncls <- stats::aggregate(list(n_classes = d$valor_ha[pos]), by = by_pos, FUN = length)
  ncls_tot <- stats::aggregate(list(n_classes_total = d$valor_ha), by = by, FUN = length)
  nomes <- nomes_por_codigo(d)
  out <- soma
  out <- merge(out, nomes, by = "cod_municipio", all.x = TRUE, sort = FALSE)
  out <- merge(out, ncls, by = g, all.x = TRUE, sort = FALSE)
  out <- merge(out, ncls_tot, by = g, all.x = TRUE, sort = FALSE)
  out$n_classes[is.na(out$n_classes)] <- 0L

  etapa(2, 3, NULL, "\u00e1rea total do munic\u00edpio (IBGE/geobr, EPSG:5880)")
  am <- ano_malha %||% if (length(unique(out$ano)) == 1L) unique(out$ano) else NULL
  area <- area_dos_codigos(unique(out$cod_municipio), dados = d, ano_malha = am,
                           cache_dir = cache_dir, usar_cache = usar_cache)
  out$area_total_ha <- as.numeric(
    stats::setNames(area$area_geobr_ha, area$cod_municipio)[out$cod_municipio])

  etapa(3, 3, NULL, "percentual mapeado e auditoria")
  out$area_total_ha[!is.na(out$area_total_ha) & out$area_total_ha <= 0] <- NA_real_
  out$pct_area_classes <- 100 * out$area_classes_ha / out$area_total_ha
  out$area_restante_ha <- out$area_total_ha - out$area_classes_ha
  out$area_restante_ha[!is.na(out$area_restante_ha) & out$area_restante_ha < 0] <- NA_real_
  out$pct_area_restante <- 100 * out$area_restante_ha / out$area_total_ha
  out$auditoria <- ifelse(
    is.na(out$pct_area_classes), NA_character_,
    ifelse(abs(100 - out$pct_area_classes) <= tolerancia, "ok", "divergente"))
  out$situacao <- ifelse(is.na(out$area_total_ha), "sem_malha", "ok")

  acima <- out$pct_area_classes > 100 + tolerancia
  if (any(acima)) {
    aviso(c("{sum(acima)} munic\u00edpio(s) com soma das classes acima da \u00e1rea do munic\u00edpio ",
            "(m\u00e1x. {fmt_num(max(out$pct_area_classes), 1)}%). Costuma acontecer com ",
            "\u00e1rea queimada (o mesmo pixel pode queimar mais de uma vez) ou com ",
            "malha antiga; veja `ano_malha` e a coluna `auditoria`."),
          class = "solosR_pct_acima")
  }
  ordem <- order(out$cod_municipio, out$ano)
  cols <- c(intersect(c("tema", "variavel", "cod_municipio", "municipio", "uf", "ano"), names(out)),
            "area_total_ha", "area_classes_ha", "pct_area_classes", "area_restante_ha",
            "pct_area_restante", "n_classes", "n_classes_total", "auditoria", "situacao")
  out <- out[ordem, cols, drop = FALSE]
  row.names(out) <- NULL
  if (isTRUE(verbose)) {
    info("Resumo: ", fmt_num(nrow(out), 0), " munic\u00edpio(s) ",
         if (length(unique(out$ano)) > 1) paste0("x ", length(unique(out$ano)), " ano(s) "),
         "a partir de ", fmt_num(nrow(d), 0), " linhas.")
  }
  tibble::as_tibble(out)
}

resumo_vazio <- function() {
  tibble::tibble(cod_municipio = character(0), municipio = character(0),
                 uf = character(0), ano = integer(0), area_total_ha = numeric(0),
                 area_classes_ha = numeric(0), pct_area_classes = numeric(0),
                 area_restante_ha = numeric(0), pct_area_restante = numeric(0),
                 n_classes = integer(0), n_classes_total = integer(0),
                 auditoria = character(0), situacao = character(0))
}
