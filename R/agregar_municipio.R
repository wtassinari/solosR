# Agregacao de qualquer tabela do solosR por municipio ---------------------

#' Soma as linhas de uma tabela do solosR por município
#'
#' Junta numa linha por município todas as linhas de um recorte da tabela
#' de [baixar_solos()], somando a coluna de área e mantendo o primeiro
#' valor não `NA` das demais colunas (ano, UF, nome da classe...). É útil
#' depois de filtrar parte das classes, por exemplo:
#'
#' ```r
#' baixar_solos(variavel = "mineracao", uf = "MG", ano = 2020) |>
#'   dplyr::filter(class_level_1 == "Industrial") |>
#'   agregar_solos_mun()
#' ```
#'
#' A soma é feita com `na.rm = TRUE` (área ausente conta como zero). Se
#' alguma coluna mantida ("meta") tiver **valores diferentes dentro do
#' mesmo município** (ex.: várias classes, vários anos), a função avisa
#' (`solosR_agregar_multivalor`) e guarda o primeiro, porque uma soma com
#' essa coluna misturada não teria um único valor certo. Para não perder
#' informação, use `por =` (ex.: `por = c("cod_municipio", "municipio",
#' "ano")` ou `"classe"`).
#'
#' @param df Tabela de [baixar_solos()] (ou [calcular_percentual_municipal()],
#'   [resumir_solos()]). Também aceita `sf` (a geometria é descartada com
#'   aviso; use [baixar_solos()] com `formato = "sf"` depois, se precisar).
#' @param col_soma Coluna somada. `NULL` (padrão) usa `area_ha` se existir,
#'   senão `valor_ha`.
#' @param drop_cols Coluna(s) descartada(s) da saída (padrão `"valor_ha"`,
#'   que é a mesma coisa que `area_ha`). `NULL` mantém todas.
#' @param por Colunas que identificam o município (padrão
#'   `c("cod_municipio", "municipio")`). Acrescente `"ano"`, `"classe"` etc.
#'   para somar separado.
#' @param avisar Se `TRUE` (padrão), avisa quando colunas meta têm mais de
#'   um valor por município.
#' @param verbose Se `TRUE` (padrão), mostra um resumo da operação;
#'   `FALSE` silencia.
#' @return `tibble` com uma linha por município (e colunas de `por`), a
#'   coluna somada (`col_soma`) e as demais colunas com o primeiro valor
#'   não `NA` de cada município.
#' @seealso [baixar_solos()] (`nivel = "total"` faz a soma de tudo antes),
#'   [resumir_solos()].
#' @export
#' @examples
#' arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
#' rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
#'                    arquivos = arq, verbose = FALSE)
#'
#' # Agropecuária (Farming) por município: 92 linhas
#' agro <- rj[rj$class_level_1 == "Farming", ]
#' nrow(agro)
#' agro_mun <- agregar_solos_mun(agro)
#' nrow(agro_mun)
#' head(agro_mun[, c("municipio", "area_ha", "pct_area_municipio")])
#' sum(agro_mun$area_ha) - sum(agro$area_ha)   # 0: nada se perde
agregar_solos_mun <- function(df, col_soma = NULL, drop_cols = "valor_ha",
                              por = c("cod_municipio", "municipio"),
                              avisar = TRUE, verbose = TRUE) {
  respeitar_verbose(verbose)
  if (!is.data.frame(df)) {
    erro("solosR_arg", "`df` deve ser um data.frame (sa\u00edda de baixar_solos()).")
  }
  if (inherits(df, "sf")) {
    if (any(!sf::st_is_empty(sf::st_geometry(df)))) {
      aviso(c("A geometria de `sf` foi descartada antes de somar. Use ",
              "`formato = \"sf\"` em baixar_solos() depois, se precisar."),
            class = "solosR_geometria_descartada")
    }
    df <- sf::st_drop_geometry(df)
  }
  df <- as.data.frame(df, stringsAsFactors = FALSE)
  if (!nrow(df)) {
    aviso("`df` est\u00e1 vazio; nada para somar.", class = "solosR_vazio")
    return(tibble::as_tibble(df))
  }
  col_soma <- col_soma %||% if ("area_ha" %in% names(df)) "area_ha" else "valor_ha"
  if (!col_soma %in% names(df) || !is.numeric(df[[col_soma]])) {
    erro("solosR_arg", "`col_soma` = \"{col_soma}\" precisa ser uma coluna num\u00e9rica de `df`.")
  }
  faltando <- setdiff(por, names(df))
  if (length(faltando)) {
    erro("solosR_arg", "Colunas de `por` ausentes em `df`: {faltando}.")
  }
  drop_cols <- setdiff(drop_cols, c(por, col_soma))
  meta <- setdiff(names(df), c(por, col_soma, drop_cols))
  # percentual sobre a area do municipio e recalculado no fim (o valor da
  # primeira linha e o de uma classe so, nao da soma)
  refazer_pct <- col_soma != "valor_ha" && "area_total_ha" %in% names(df) &&
    "pct_area_municipio" %in% meta
  if (refazer_pct) meta <- setdiff(meta, "pct_area_municipio")

  key <- do.call(paste, c(lapply(por, function(v) df[[v]]), list(sep = "\r")))
  grupos <- unique(key)
  gid <- match(key, grupos)

  # avisa colunas meta com mais de um valor por municipio
  if (isTRUE(avisar) && length(meta)) {
    diverge <- vapply(meta, function(v) {
      x <- df[[v]]
      ok <- !is.na(x)
      if (!any(ok)) return(FALSE)
      n <- vapply(split(as.character(x[ok]), gid[ok]), function(s) length(unique(s)),
                  integer(1))
      any(n > 1L)
    }, logical(1))
    diverge <- names(diverge)[diverge]
    if (length(diverge)) {
      aviso(c("Coluna(s) com mais de um valor por munic\u00edpio: {diverge}. ",
              "A fun\u00e7\u00e3o guarda o primeiro valor n\u00e3o `NA`; para separar, ",
              "use `por =` (ex.: por = c(\"cod_municipio\", \"municipio\", \"ano\"))."),
            class = "solosR_agregar_multivalor")
    }
  }

  # primeira linha de cada grupo em ordem de aparicao
  prim <- which(!duplicated(gid))
  out <- df[prim, c(por, meta), drop = FALSE]
  row.names(out) <- NULL
  # meta: primeiro valor nao NA de cada grupo
  for (v in meta) {
    x <- df[[v]]
    idx <- which(!is.na(x))
    if (!length(idx)) next
    f <- idx[!duplicated(gid[idx])]
    pos <- match(gid[f], gid[prim])
    out[[v]][pos] <- x[f]
  }
  soma <- df[[col_soma]]
  soma[is.na(soma)] <- 0
  out[[col_soma]] <- as.numeric(stats::aggregate(list(a = soma), list(g = gid),
                                                FUN = sum)$a)
  if (refazer_pct) {
    tot <- as.numeric(df$area_total_ha[prim])
    out$pct_area_municipio <- 100 * out[[col_soma]] / tot
    out$pct_area_municipio[!is.na(tot) & tot <= 0] <- NA_real_
  }
  ord_key <- do.call(order, unname(as.list(out[por])))
  out <- out[ord_key, c(por, setdiff(names(out), por)), drop = FALSE]
  row.names(out) <- NULL
  if (isTRUE(verbose)) {
    info(sprintf("Agregado por %s: %s -> %s linha(s); `%s` somada (%s no total).",
                 paste(por, collapse = " + "), fmt_num(nrow(df), 0),
                 fmt_num(nrow(out), 0), col_soma, fmt_num(sum(soma), 1)))
  }
  tibble::as_tibble(out)
}
