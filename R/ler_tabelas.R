# Leitura das planilhas do MapBiomas e padronização ------------------------
#
# Todas as estatísticas do MapBiomas usam o mesmo desenho: uma linha por
# recorte territorial (e classe) e uma coluna por ano (`y1985`, `y2025`...).
# O valor é a área em hectares. O pacote converte para o formato longo
# ("tidy") com o esquema canônico abaixo.
#
# Esquema canônico (padronizar_tabela()):
#   fonte_id, tema, variavel, colecao,
#   cod_municipio (texto, 7 dígitos), municipio, uf (sigla), nome_uf, bioma,
#   ano (inteiro), valor_ha (numérico),
#   classe_id, classe (nome), classe_pt (nome em português, quando h\u00e1 legenda),
#   class_level_0..4 (+ cod_class_level_0..4) ou, em outros temas,
#   classe_irrigacao, classe_agricultura, classe_transicao, classe_segunda_safra.

ABAS_DADOS <- "^(COVERAGE|ANNUAL|WATER|MINED|IRRIGATION|AGRICULTURE|SECONDARY|CROP|FIRE|DEFOREST)"
ABAS_IGNORAR <- "(READ|PIVOT|METADATA|LEGEND|LEGENDA)"

escolher_aba <- function(abas) {
  ok <- grepl(ABAS_DADOS, abas, ignore.case = TRUE) &
    !grepl(ABAS_IGNORAR, abas, ignore.case = TRUE)
  if (any(ok)) return(abas[which(ok)[1]])
  ok2 <- !grepl(ABAS_IGNORAR, abas, ignore.case = TRUE)
  if (any(ok2)) return(abas[which(ok2)[1]])
  erro("solosR_formato", paste0("Nenhuma aba de dados encontrada em: ",
                                paste(abas, collapse = ", ")))
}

# Lê a planilha (tudo como texto; a conversão é feita depois, com regras
# explícitas) e devolve lista(df, aba, arquivo).
ler_planilha <- function(arquivo, aba = NULL) {
  abas <- readxl::excel_sheets(arquivo)
  if (is.null(aba)) aba <- escolher_aba(abas)
  df <- suppressMessages(readxl::read_excel(arquivo, sheet = aba, col_types = "text",
                                            guess_max = 5000, .name_repair = "minimal"))
  names(df) <- limpar_nomes(names(df))
  list(df = as.data.frame(df, stringsAsFactors = FALSE), aba = aba, arquivo = arquivo)
}

limpar_nomes <- function(nms) {
  nms <- sub("^\ufeff", "", nms)
  nms <- tolower(trimws(nms))
  nms <- gsub("[][(){}]", "", nms)
  nms <- gsub("[^a-z0-9_]+", "_", nms)
  gsub("_+", "_", nms)
}

# Número aceitando ponto ou v\u00edrgula decimal e texto vazio como NA.
num <- function(x) {
  if (is.numeric(x)) return(as.numeric(x))
  x <- trimws(as.character(x))
  x[x %in% c("", "-", "--", "NA", "na", "N/A", "null")] <- NA
  vir <- grepl(",", x, fixed = TRUE) & grepl("\\.", x, fixed = TRUE)
  x[vir] <- gsub("\\.", "", x[vir])
  x <- gsub(",", ".", x, fixed = TRUE)
  suppressWarnings(as.numeric(x))
}

# Mapa de renomea\u00e7\u00e3o comum a todos os layouts.
renomear_comum <- function(df) {
  mapa <- c(
    geocode = "cod_municipio", geocode_municipality = "cod_municipio",
    municipality_geocode = "cod_municipio", municipality_code = "cod_municipio",
    municipality = "municipio", city = "municipio", territory_name = "municipio",
    state_acronym = "uf",
    state = "nome_uf", biome = "bioma", region = "regiao",
    category_name = "categoria_territorio",
    irrigation_class_id = "classe_irrigacao_id",
    irrigation_class_name = "classe_irrigacao",
    agriculture_class_id = "classe_agricultura_id",
    agriculture_class_name = "classe_agricultura",
    transition_class_id = "classe_transicao_id",
    transition_class_name = "classe_transicao",
    x2nd_crop_class_id = "classe_segunda_safra_id",
    x2nd_crop_class_name = "classe_segunda_safra",
    class_name = "classe",
    class = "classe_id"
  )
  nms <- names(df)
  nms[nms %in% names(mapa)] <- mapa[nms[nms %in% names(mapa)]]
  # class_id s\u00f3 vira classe_id se n\u00e3o houver outro (evita duplica\u00e7\u00e3o)
  if ("class_id" %in% nms && !"classe_id" %in% nms) nms[nms == "class_id"] <- "classe_id"
  # "municipio" duplicado (ex.: irriga\u00e7\u00e3o) -> mant\u00e9m o primeiro
  dup <- duplicated(nms)
  if (any(dup)) nms[dup] <- paste0(nms[dup], "_dup")
  names(df) <- nms
  df
}

# Aplica regras espec\u00edficas por layout (mineracao: class_level_1/2 = atividade
# e superf\u00edcie; irriga\u00e7\u00e3o: hierarquia da irriga\u00e7\u00e3o em class_level_1).
ajustar_layout <- function(df, layout) {
  if (layout %in% c("cobertura", "transicao")) {
    for (k in 0:4) {
      v <- paste0("class_level_", k)
      if (v %in% names(df)) {
        sep <- separar_codigo_classe(df[[v]])
        df[[paste0("cod_class_level_", k)]] <- sep$codigo
        df[[v]] <- sep$rotulo
      }
    }
  }
  if (layout == "irrigacao" && "classe_irrigacao" %in% names(df)) {
    df$class_level_1 <- df$classe_irrigacao
    df$class_level_2 <- if ("classe_agricultura" %in% names(df)) df$classe_agricultura else NA_character_
  }
  if (layout == "mineracao" && "classe" %in% names(df) && !"class_level_2" %in% names(df)) {
    df$class_level_2 <- df$classe  # subst\u00e2ncia (ex.: "Sem Subst\u00e2ncia", "Ouro")
  }
  df
}

#' Converte a tabela larga do MapBiomas (uma coluna por ano) em formato longo
#' e padroniza colunas (código do município, UF, classes, valor).
#'
#' @param df data.frame bruto (saída de ler_planilha()).
#' @param f Linha do catálogo (fonte_id, tema, variavel, colecao, layout).
#' @return tibble no esquema canônico.
#' @noRd
padronizar_tabela <- function(df, f) {
  if (nrow(df) == 0) {
    erro("solosR_formato", paste0("A aba lida de `", f$id, "` est\u00e1 vazia."))
  }
  df <- renomear_comum(df)
  df <- ajustar_layout(df, f$layout)

  nms <- names(df)
  ky <- which(colunas_ano(nms))
  if (length(ky) == 0) {
    erro("solosR_formato", paste0(
      "Nenhuma coluna de ano (y1985, 2020...) em `", f$id, "`. ",
      "O layout do arquivo pode ter mudado; veja data-raw/atualizar_catalogo.R."))
  }
  base <- df[, -ky, drop = FALSE]
  anos <- padronizar_ano(nms[ky])

  n <- nrow(base)
  longos <- lapply(seq_along(ky), function(k) {
    data.frame(.i = seq_len(n), ano = anos[k], valor_ha = num(df[[ky[k]]]),
               stringsAsFactors = FALSE)
  })
  longo <- do.call(rbind, longos)
  out <- base[longo$.i, , drop = FALSE]
  out$ano <- longo$ano
  out$valor_ha <- longo$valor_ha
  rownames(out) <- NULL
  out <- out[!is.na(out$ano) & !is.na(out$valor_ha), , drop = FALSE]

  if (!"cod_municipio" %in% names(out)) {
    if (f$layout == "territorio" && "municipio" %in% names(out)) {
      # "Riachuelo - RN" -> cod n\u00e3o existe: fica como nome (sem malha)
      out$cod_municipio <- NA_character_
    } else {
      erro("solosR_schema", paste0(
        "Coluna de c\u00f3digo do munic\u00edpio n\u00e3o encontrada em `", f$id,
        "` (colunas: ", paste(utils::head(nms, 12), collapse = ", "), "...)."))
    }
  }
  out$cod_municipio <- padronizar_cod_municipio(out$cod_municipio, origem = f$id)
  # descarta linhas sem c\u00f3digo v\u00e1lido (avisos j\u00e1 emitidos)
  out <- out[!is.na(out$cod_municipio), , drop = FALSE]

  if (!"uf" %in% names(out)) out$uf <- uf_por_codigo(out$cod_municipio)
  out$uf <- normalizar_uf(out$uf, silencioso = TRUE)
  sem_uf <- is.na(out$uf)
  out$uf[sem_uf] <- uf_por_codigo(out$cod_municipio[sem_uf])

  # nome do munic\u00edpio: remove sufixo " - UF" e acentos s\u00e3o mantidos
  if ("municipio" %in% names(out)) {
    out$municipio <- trimws(sub("\\s+-\\s+[A-Z]{2}$", "", out$municipio))
  }

  if ("classe_id" %in% names(out)) out$classe_id <- so_digitos(out$classe_id)
  if (!"classe" %in% names(out)) out$classe <- rep(NA_character_, nrow(out))
  # nome em portugu\u00eas a partir da legenda oficial (cobertura 30 m)
  out$classe_pt <- if ("classe_id" %in% names(out)) nome_pt_classe(out$classe_id) else rep(NA_character_, nrow(out))
  # Layouts sem legenda (mineração: substância; fogo; água; transição) já vêm
  # em português na coluna `classe`.
  sem_legenda <- !("classe_id" %in% names(out)) || !identical(f$layout, "cobertura")
  if (sem_legenda && "classe" %in% names(out)) out$classe_pt <- out$classe

  out$fonte_id <- f$id
  out$tema <- f$tema
  out$variavel <- f$variavel
  out$colecao <- f$colecao

  primeiro <- c("fonte_id", "tema", "variavel", "colecao", "cod_municipio",
                "municipio", "uf", "nome_uf", "bioma", "ano", "valor_ha",
                "classe_id", "classe", "classe_pt")
  out <- out[, c(intersect(primeiro, names(out)),
                 setdiff(names(out), primeiro)), drop = FALSE]
  tibble::as_tibble(out)
}

# Nome em portugu\u00eas da classe a partir do c\u00f3digo da legenda (Cole\u00e7\u00e3o 11).
nome_pt_classe <- function(classe_id) {
  leg <- tryCatch(legenda_cobertura(), error = function(e) NULL)
  if (is.null(leg) || is.null(classe_id)) return(rep(NA_character_, length(classe_id)))
  leg$nome_pt[match(as.character(classe_id), as.character(leg$classe_id))]
}

# N\u00famero de n\u00edveis hier\u00e1rquicos dispon\u00edveis na tabela (0..4).
niveis_disponiveis <- function(dados) {
  nv <- grep("^class_level_[0-4]$", names(dados), value = TRUE)
  nv[vapply(nv, function(v) any(!is.na(dados[[v]])), logical(1))]
}
