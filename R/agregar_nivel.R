# Agregacao por nivel da hierarquia de classes -----------------------------

# Colunas da hierarquia do MapBiomas (codigo + nome por nivel).
cols_nivel <- function(d) {
  lapply(0:4, function(k) {
    nome <- sprintf("class_level_%d", k)
    cod <- sprintf("cod_class_level_%d", k)
    list(k = k, nome = nome, cod = cod,
         tem = nome %in% names(d) && any(!is.na(d[[nome]])))
  })
}

# "total" | NULL | inteiro 0-4 -> inteiro (5 = total, NULL = sem agregacao)
resolver_nivel <- function(nivel) {
  if (is.null(nivel)) return(NULL)
  if (is.character(nivel) && length(nivel) == 1L &&
      tolower(nivel) %in% c("total", "todos", "soma")) return(5L)
  n <- suppressWarnings(as.integer(nivel))
  if (length(nivel) != 1L || is.na(n) || n < 0L || n > 4L) {
    erro("solosR_arg", "`nivel` deve ser `NULL`, um inteiro de 0 a 4 ",
         "(class_level_0 a class_level_4) ou \"total\" (soma de todas as classes).")
  }
  n
}

# Soma `valor_ha` por municipio x ano no nivel pedido.
#
# nivel = 0..4: uma linha por municipio, ano e classe do nivel (soma das
# classes mais finas que pertencem a ela).
# nivel = "total" (5): uma linha por municipio e ano, com todas as classes
# somadas (`classe = "Total"`).
agregar_nivel <- function(d, nivel) {
  if (is.null(nivel) || !nrow(d)) return(d)
  if (!"valor_ha" %in% names(d)) return(d)
  cn <- cols_nivel(d)
  chave <- intersect(c("tema", "variavel", "fonte_id", "cod_municipio", "municipio",
                       "uf", "nome_uf", "ano"), names(d))
  if (nivel == 5L) {
    cols <- chave
    names(cols) <- NULL
    by <- stats::setNames(lapply(cols, function(v) d[[v]]), cols)
    agg <- stats::aggregate(list(valor_ha = d$valor_ha), by = by,
                            FUN = function(x) sum(x, na.rm = TRUE))
    n_cls <- stats::aggregate(list(n_classes = d$valor_ha), by = by,
                              FUN = function(x) sum(!is.na(x) & x > 0))
    agg <- merge(agg, n_cls, by = cols, sort = FALSE)
    agg$classe <- "Total"
    return(agg[, c(chave, "valor_ha", "n_classes", "classe"), drop = FALSE])
  }
  if (!cn[[nivel + 1L]]$tem) {
    aviso(c("Nenhuma classe no n\u00edvel {nivel} (coluna `class_level_{nivel}` vazia ",
            "para esta(s) vari\u00e1vel(is)). Tabela devolvida sem agregar."),
          class = "solosR_nivel_vazio")
    return(d)
  }
  cols <- c(chave, cn[[nivel + 1L]]$nome, cn[[nivel + 1L]]$cod)
  cols <- unique(cols)
  # codigo sem valor (ex.: cod_class_level_0 = NA) nao pode virar NA na chave
  if (anyNA(d[[cn[[nivel + 1L]]$cod]])) d[[cn[[nivel + 1L]]$cod]] <- ""
  by <- stats::setNames(lapply(cols, function(v) d[[v]]), cols)
  agg <- stats::aggregate(list(valor_ha = d$valor_ha), by = by,
                          FUN = function(x) sum(x, na.rm = TRUE))
  n_cls <- stats::aggregate(list(n_classes = d$valor_ha), by = by,
                            FUN = function(x) sum(!is.na(x) & x > 0))
  agg <- merge(agg, n_cls, by = cols, sort = FALSE)
  # codigo sempre como texto ("1.1"), como no MapBiomas
  agg[[cn[[nivel + 1L]]$cod]] <- as.character(agg[[cn[[nivel + 1L]]$cod]])
  agg$classe <- agg[[cn[[nivel + 1L]]$nome]]
  agg$classe_id <- agg[[cn[[nivel + 1L]]$cod]]
  agg <- agg[, c(chave, cn[[nivel + 1L]]$nome, cn[[nivel + 1L]]$cod,
                 "valor_ha", "n_classes", "classe", "classe_id"), drop = FALSE]
  agg <- agg[order(agg$cod_municipio, agg$ano, agg[[cn[[nivel + 1L]]$nome]]), ,
             drop = FALSE]
  row.names(agg) <- NULL
  agg
}
