# Percentual sobre a área total do município ---------------------------------

#' Percentual municipal das classes do MapBiomas
#'
#' Calcula a área de cada classe (em ha) e o seu percentual em relação à
#' **área total do município** (`pct_area_municipio`), obtida com
#' [area_municipal_solos()] (geobr, EPSG:5880, `area_km2 * 100`). Quando a
#' tabela tem hierarquia de classes (cobertura 30 m: `class_level_0` a
#' `class_level_4`), calcula também `pct_dentro_tema`, que é a participação
#' da classe dentro da classe imediatamente acima na hierarquia (`area_pai_ha`)
#' — por exemplo, quanto de cada tipo de lavoura existe dentro de
#' "Agriculture" (`Soja / Temporary Crop`) ou quanto de `Pasture` existe
#' dentro de `Farming`. Em temas sem hierarquia, a classe "mãe" é o total do
#' tema no município/ano.
#'
#' Regras explícitas de tratamento:
#'
#' * Município sem malha no geobr: `area_total_ha = NA`,
#'   `pct_area_municipio = NA` e `situacao = "sem_malha"` (com aviso).
#' * `area_total_ha` igual a zero ou negativa: `situacao = "area_zero"`
#'   (percentual `NA`, nunca `Inf`).
#' * `valor_ha` ausente (`NA`) é tratado como zero na soma (o MapBiomas
#'   publica zeros, não NAs).
#' * Auditoria (`auditar = TRUE`, `area_ref = "geobr"`): compara a soma de
#'   todas as classes com a área municipal. Diferença maior que
#'   `tolerancia` (%) é sinalizada em `auditoria = "divergente"` (malha do
#'   IBGE e máscara do MapBiomas não coincidem exatamente; em municípios
#'   costeiros a diferença é maior).
#' * Percentual acima de `100 + tolerancia` gera aviso
#'   `solosR_pct_acima`.
#'
#' @param dados `tibble` de [baixar_solos()] (ou com colunas
#'   `cod_municipio`, `ano`, `valor_ha` e as de classe).
#' @param ano Ano(s) a incluir. `NULL` mantém todos.
#' @param periodo Anos a manter: vetor de anos ou `c(primeiro, ultimo)`.
#'   Equivale a passar vários valores em `ano`.
#' @param uf UF(s) a incluir (sigla, nome ou código).
#' @param cod_municipio Código(s) IBGE de 7 dígitos (um ou vários).
#' @param municipio Nome(s) do(s) município(s) (um ou vários), sem se importar
#'   com acentos e caixa; aceita também códigos de 7 dígitos. Vale a união
#'   com `cod_municipio`. Nomes não encontrados geram aviso.
#' @param nivel Nível hierárquico usado como classe (0 = mais geral, 4 =
#'   mais detalhado). Níveis inexistentes na tabela são ignorados e o nível
#'   máximo disponível é usado (`classe` para temas sem hierarquia).
#' @param por Colunas extras de agrupamento (ex.: `"classe_irrigacao"`).
#' @param area_ref `"geobr"` (padrão) usa a malha municipal; `"fonte"` usa a
#'   soma de todas as classes do próprio dado (exige o dado completo do
#'   município/ano).
#' @param ano_malha Ano da malha do IBGE (veja [area_municipal_solos()]).
#' @param tolerancia Tolerância (%) para a auditoria de área.
#' @param auditar Se `TRUE`, inclui a comparação soma das classes x área
#'   municipal.
#' @param cache_dir Diretório de cache (malha do geobr).
#' @param usar_cache Usa a malha salva em cache.
#' @param verbose Mostra as etapas (Etapa 1/4 ... 4/4); `FALSE` silencia.
#' @return `tibble` com `tema`, `variavel`, `fonte_id`, `cod_municipio`,
#'   `municipio`, `uf`, `ano`, colunas de classe, `area_ha`,
#'   `area_total_ha`, `pct_area_municipio`, `area_pai_ha`,
#'   `pct_dentro_tema`, `soma_classes_ha`, `divergencia_area_pct`,
#'   `auditoria` e `situacao`.
#' @export
#' @examples
#' \donttest{
#' # Dados reais do RJ (arquivo embutido, 2015-2020); usa a malha do geobr
#' dados <- baixar_solos(fonte = "cobertura_30m", uf = "RJ", periodo = 2015:2020,
#'                       arquivos = system.file("extdata", "rj_cobertura_30m_col11.xlsx",
#'                                              package = "solosR"), verbose = FALSE)
#' pct <- calcular_percentual_municipal(dados, ano = 2020, uf = "RJ", nivel = 1)
#' subset(pct, pct_area_municipio > 5)
#' }
calcular_percentual_municipal <- function(dados, ano = NULL, periodo = NULL,
                                          uf = NULL, cod_municipio = NULL,
                                          municipio = NULL,
                                          nivel = 4L, por = NULL,
                                          area_ref = c("geobr", "fonte"), ano_malha = NULL,
                                          tolerancia = 2, auditar = TRUE,
                                          cache_dir = NULL, usar_cache = TRUE,
                                          verbose = TRUE) {
  area_ref <- match.arg(area_ref)
  respeitar_verbose(verbose)
  if (!is.null(periodo)) {
    periodo <- as.integer(periodo)
    if (length(periodo) == 2L) periodo <- seq(periodo[1], periodo[2])
    ano <- unique(c(ano, periodo))
  }
  etapa(1, 4, NULL, "conferindo os dados (", fmt_num(nrow(dados), 0), " linhas)")
  dados <- verificar_esquema(dados)
  nivel <- as.integer(nivel)
  if (length(nivel) != 1L || is.na(nivel) || nivel < 0L || nivel > 4L) {
    erro("solosR_arg", "`nivel` deve ser um inteiro entre 0 e 4.")
  }
  if (length(ano) && any(is.na(suppressWarnings(as.integer(ano))))) {
    erro("solosR_arg", "`ano` deve ser inteiro (ex.: 2020).")
  }

  recorte <- resolver_recorte(cod_municipio, municipio, uf = uf)
  d <- filtrar_dados(dados, ano = ano, uf = uf, recorte = recorte)
  if (nrow(d) == 0) {
    aviso("Nenhuma linha ap\u00f3s os filtros (`ano`, `uf`, `cod_municipio`, `municipio`).",
          class = "solosR_vazio")
    return(tibble::as_tibble(d))
  }

  etapa(2, 4, NULL, "aplicando o recorte: ", fmt_num(length(unique(d$cod_municipio)), 0),
        " munic\u00edpio(s), ano(s) ", paste(range(d$ano), collapse = "-"))
  nv_todos <- niveis_disponiveis(d)
  nv <- nv_todos[as.integer(sub(".*_", "", nv_todos)) <= nivel]
  chave_classe <- if (length(nv)) nv else "classe"
  if (chave_classe[1] == "classe" && !"classe" %in% names(d)) {
    erro("solosR_schema", "Sem colunas de classe (`class_level_*` ou `classe`).")
  }
  chave_classe <- intersect(chave_classe, names(d))
  chave <- unique(c("tema", "variavel", "fonte_id", "cod_municipio", "ano",
                    chave_classe, por))

  d$valor_ha[is.na(d$valor_ha)] <- 0
  base_keys <- unique(c("tema", "variavel", "fonte_id", "cod_municipio", "ano", por))
  agg <- agregar_soma(d, chave)
  nomes_municipio <- nomes_por_codigo(d)
  agg <- merge(agg, nomes_municipio, by = "cod_municipio", all.x = TRUE, sort = FALSE)

  # Área total (denominador)
  if (area_ref == "geobr") {
    # ano da malha: o informado; senão o ano do dado (quando único)
    am <- ano_malha %||% if (length(ano) == 1L) ano else NULL
    etapa(3, 4, NULL, "obtendo a \u00e1rea total do munic\u00edpio (geobr",
          if (is.null(am)) "" else paste0(", malha ", am), ", EPSG:5880)")
    area <- area_dos_codigos(unique(agg$cod_municipio), dados = d, ano_malha = am,
                             cache_dir = cache_dir, usar_cache = usar_cache)
    agg <- merge(agg, area, by = "cod_municipio", all.x = TRUE, sort = FALSE)
    if ("area_geobr_ha" %in% names(agg)) {
      agg$area_total_ha <- agg$area_geobr_ha
      agg$area_geobr_ha <- NULL
    }
  } else {
    etapa(3, 4, NULL, "somando a \u00e1rea das classes como denominador (area_ref = \"fonte\")")
    tot <- agregar_soma(transform(d, .todas = "total"),
                        unique(c("cod_municipio", "ano", "tema", "variavel", ".todas")))
    names(tot)[names(tot) == "area_ha"] <- "area_total_ha"
    agg <- merge(agg, tot, by = intersect(names(agg), names(tot)), all.x = TRUE, sort = FALSE)
  }

  etapa(4, 4, NULL, "calculando percentuais", if (isTRUE(auditar)) " e auditoria da soma" else "")
  # Percentual sobre a área municipal
  agg$area_total_ha <- as.numeric(agg$area_total_ha)
  agg$area_ha <- as.numeric(agg$area_ha)
  zero <- !is.na(agg$area_total_ha) & agg$area_total_ha <= 0
  agg$area_total_ha[zero] <- NA_real_
  agg$pct_area_municipio <- 100 * agg$area_ha / agg$area_total_ha

  # Área da classe imediatamente acima na hierarquia (ex.: Pasture -> Farming,
  # Agriculture -> Farming, Soja -> Temporary Crop) e percentual dentro dela.
  # Para temas sem hierarquia (ex.: fogo por classe, ciclos de cultivo),
  # a classe "mãe" é o total do tema/ano/município.
  d$area_pai_ha <- calcular_area_pai(d, nv_todos, base_keys)
  agg <- juntar_primeiro(agg, d, chave, "area_pai_ha")
  if ("classe_id" %in% names(d)) agg <- juntar_primeiro(agg, d, chave, "classe_id")
  # Nomes da classe (en/pt) só nas folhas (nivel = mais detalhado)
  if (length(nv) == length(nv_todos)) {
    for (col in c("classe", "classe_pt")) {
      if (col %in% names(d) && any(!is.na(d[[col]]))) agg <- juntar_primeiro(agg, d, chave, col)
    }
  }
  agg$pct_dentro_tema <- 100 * agg$area_ha / agg$area_pai_ha

  # Auditoria: soma de todas as classes x área municipal
  if (isTRUE(auditar)) {
    soma <- agregar_soma(d, c("cod_municipio", "ano", "tema", "variavel"))
    names(soma)[names(soma) == "area_ha"] <- "soma_classes_ha"
    agg <- merge(agg, soma, by = intersect(names(agg), names(soma)), all.x = TRUE, sort = FALSE)
    agg$divergencia_area_pct <- 100 * (agg$soma_classes_ha - agg$area_total_ha) / agg$area_total_ha
    agg$auditoria <- ifelse(
      is.na(agg$divergencia_area_pct), NA_character_,
      ifelse(abs(agg$divergencia_area_pct) <= tolerancia, "ok", "divergente"))
  }

  agg$situacao <- ifelse(zero, "area_zero",
                         ifelse(is.na(agg$area_total_ha), "sem_malha", "ok"))
  if (isTRUE(auditar) && "auditoria" %in% names(agg)) {
    info("Auditoria da soma das classes x malha: ",
         sum(agg$auditoria == "ok", na.rm = TRUE), " ok, ",
         sum(agg$auditoria == "divergente", na.rm = TRUE), " divergente(s) (toler\u00e2ncia ",
         tolerancia, "%)")
  }

  acima <- !is.na(agg$pct_area_municipio) & agg$pct_area_municipio > 100 + tolerancia
  if (any(acima)) {
    aviso(c("Percentual acima de 100% em {sum(acima)} linha(s) (m\u00e1x. ",
            "{fmt_num(max(agg$pct_area_municipio), 1)}%). ",
            "Isso costuma indicar que a soma inclui n\u00edveis hier\u00e1rquicos ",
            "repetidos; use `nivel` ou `auditar = TRUE`."),
          class = "solosR_pct_acima")
  }
  if (any(agg$situacao == "sem_malha")) {
    aviso(c("{sum(agg$situacao == 'sem_malha')} munic\u00edpio(s) sem malha no geobr: ",
            "{paste(utils::head(unique(agg$cod_municipio[agg$situacao == 'sem_malha']), 5), collapse = ', ')}. ",
            "Percentual fica `NA`."),
          class = "solosR_sem_malha")
  }

  chaves <- unique(c("tema", "variavel", "fonte_id", "cod_municipio", "municipio", "uf",
                     "ano", chave_classe, por))
  meio <- c("classe_id", "classe", "classe_pt", "area_ha", "area_total_ha", "pct_area_municipio", "area_pai_ha",
            "pct_dentro_tema", "soma_classes_ha", "divergencia_area_pct",
            "auditoria", "situacao")
  agg <- agg[, c(intersect(chaves, names(agg)), intersect(meio, names(agg))), drop = FALSE]
  # Ordem: município, ano e, depois, os códigos da hierarquia (1.2, 1.2.1...)
  cols_cod <- intersect(paste0("cod_", chave_classe), names(agg))
  chaves_ordem <- lapply(cols_cod, function(v) agg[[v]])
  if (!length(chaves_ordem)) chaves_ordem <- lapply(chave_classe, function(v) agg[[v]])
  ordem <- do.call(order, c(list(agg[["cod_municipio"]], agg[["ano"]]), chaves_ordem))
  tibble::as_tibble(agg[ordem, , drop = FALSE])
}

# Confere se o data.frame tem o esquema m\u00ednimo e padroniza tipos.
verificar_esquema <- function(dados) {
  if (!is.data.frame(dados)) {
    erro("solosR_arg", "`dados` deve ser um data.frame (use baixar_solos()).")
  }
  obrig <- c("cod_municipio", "ano", "valor_ha")
  falta <- setdiff(obrig, names(dados))
  if (length(falta)) {
    erro("solosR_schema", paste0(
      "Faltam colunas em `dados`: ", paste(falta, collapse = ", "),
      ". Use o resultado de baixar_solos()."))
  }
  dados <- as.data.frame(dados)
  dados$cod_municipio <- as.character(dados$cod_municipio)
  dados$ano <- as.integer(dados$ano)
  dados$valor_ha <- as.numeric(dados$valor_ha)
  if (!"tema" %in% names(dados)) dados$tema <- ""
  if (!"variavel" %in% names(dados)) dados$variavel <- ""
  if (!"fonte_id" %in% names(dados)) dados$fonte_id <- ""
  # aggregate() descarta grupos com NA na chave: tabelas montadas à mão
  # sem esses campos continuam funcionando.
  for (v in c("tema", "variavel", "fonte_id")) {
    dados[[v]] <- as.character(dados[[v]])
    dados[[v]][is.na(dados[[v]])] <- ""
  }
  dados
}

filtrar_dados <- function(d, ano = NULL, uf = NULL, cod_municipio = NULL,
                          municipio = NULL, recorte = NULL) {
  if (!is.null(ano)) d <- d[d$ano %in% as.integer(ano), , drop = FALSE]
  if (!is.null(uf) && "uf" %in% names(d)) d <- d[d$uf %in% normalizar_uf(uf), , drop = FALSE]
  if (is.null(recorte)) recorte <- resolver_recorte(cod_municipio, municipio, uf = uf)
  d <- recortar_municipios(d, recorte)
  d
}

# soma de valor_ha por chaves, sem dependências externas
agregar_soma <- function(d, chaves) {
  chaves <- unique(chaves)
  # aggregate() descarta grupos com NA em qualquer chave: remove antes
  # (acontece com tabela montada à mão sem `tema`/`variavel`).
  na <- Reduce(`|`, lapply(chaves, function(v) is.na(d[[v]])))
  d <- d[!na, , drop = FALSE]
  f <- lapply(chaves, function(v) d[[v]])
  r <- stats::aggregate(list(area_ha = d$valor_ha), by = f, FUN = function(x) sum(x, na.rm = TRUE))
  names(r)[seq_along(chaves)] <- chaves
  for (v in chaves) if (is.integer(d[[v]])) r[[v]] <- as.integer(r[[v]])
  r
}

# Junta a `col` de `d` (primeiro valor de cada grupo `chave`) a `agg`.
juntar_primeiro <- function(agg, d, chave, col) {
  # Temas sem hierarquia (ex.: fogo por classe) usam `classe` como chave:
  # a coluna já está em `agg` e não precisa (nem pode) ser juntada.
  if (col %in% chave) return(agg)
  na <- Reduce(`|`, lapply(chave, function(v) is.na(d[[v]])))
  d <- d[!na, , drop = FALSE]
  r <- stats::aggregate(list(.v = d[[col]]), by = lapply(chave, function(v) d[[v]]),
                        FUN = function(x) x[1])
  names(r)[seq_along(chave)] <- chave
  names(r)[names(r) == ".v"] <- col
  merge(agg, r, by = chave, all.x = TRUE, sort = FALSE)
}

# Chave de texto por linha (para casar grupos entre tabelas).
chave_linhas <- function(d, cols) {
  do.call(paste, c(lapply(cols, function(v) as.character(d[[v]])), sep = "\r"))
}

# Área da classe "mãe" de cada linha: o total da classe um nível acima na
# hierarquia (class_level_0..k). Linhas que repetem o nível acima (ex.:
# "3.1. Pasture" em class_level_2 e class_level_3) usam como mãe o nível
# em que a classe aparece pela última vez.
calcular_area_pai <- function(d, nv, base) {
  if (!length(nv) || nv[1] == "classe") {
    tot <- agregar_soma(d, base)
    return(tot$area_ha[match(chave_linhas(d, base), chave_linhas(tot, base))])
  }
  prof <- rep(0L, nrow(d))
  if (length(nv) >= 2) {
    for (k in 2:length(nv)) {
      a <- d[[nv[k]]]
      b <- d[[nv[k - 1]]]
      dif <- !is.na(a) & !is.na(b) & a != b
      prof[dif] <- k - 1L
    }
  }
  area <- rep(NA_real_, nrow(d))
  for (k in unique(prof)) {
    sel <- which(prof == k)
    kk <- unique(c(base, if (k >= 1L) nv[seq_len(k)]))
    # a classe mãe soma TODAS as linhas que compartilham o caminho até k-1
    # (os "irmãos" podem estar em profundidades diferentes)
    s <- agregar_soma(d, kk)
    area[sel] <- s$area_ha[match(chave_linhas(d[sel, , drop = FALSE], kk),
                                 chave_linhas(s, kk))]
  }
  area
}

nomes_por_codigo <- function(d) {
  if (!all(c("municipio", "uf") %in% names(d))) {
    return(data.frame(cod_municipio = unique(d$cod_municipio),
                      municipio = NA_character_, uf = uf_por_codigo(unique(d$cod_municipio)),
                      stringsAsFactors = FALSE))
  }
  r <- unique(d[, c("cod_municipio", "municipio", "uf")])
  r[!duplicated(r$cod_municipio), , drop = FALSE]
}

# Junta a área municipal (malha do ano, quando poss\u00edvel) aos c\u00f3digos.
area_dos_codigos <- function(cods, dados, ano_malha = NULL, cache_dir = NULL,
                             usar_cache = TRUE) {
  cods <- unique(as.character(cods[!is.na(cods)]))
  if (!length(cods)) {
    return(data.frame(cod_municipio = character(0), area_geobr_ha = numeric(0),
                      stringsAsFactors = FALSE))
  }
  ufs <- unique(uf_por_codigo(cods))
  ufs <- ufs[!is.na(ufs)]
  partes <- lapply(ufs, function(u) {
    a <- tryCatch(
      obter_area_municipal(u, ano_malha = ano_malha, cache_dir = cache_dir,
                           usar_cache = usar_cache),
      error = function(e) {
        aviso(c("N\u00e3o foi poss\u00edvel obter a malha de {.val {u}}: {conditionMessage(e)}"),
              class = "solosR_malha_falhou")
        NULL
      })
    if (is.null(a)) return(NULL)
    a[, intersect(c("cod_municipio", "municipio", "uf", "ano_malha", "area_total_ha"),
                  names(a)), drop = FALSE]
  })
  partes <- Filter(Negate(is.null), partes)
  if (!length(partes)) {
    return(data.frame(cod_municipio = cods, area_total_ha = NA_real_,
                      stringsAsFactors = FALSE))
  }
  r <- unique(do.call(rbind, partes))
  names(r)[names(r) == "area_total_ha"] <- "area_geobr_ha"
  if ("municipio" %in% names(r)) r$municipio <- NULL
  if ("uf" %in% names(r)) r$uf <- NULL
  r
}


#' Percentual do município de um grupo de classes
#'
#' Soma a área de várias classes (por exemplo, todas as florestas nativas,
#' ou toda a vegetação nativa) e calcula o percentual sobre a área total do
#' município, em EPSG:5880. É a forma mais rápida de montar indicadores como
#' "% de remanescente florestal", "% de vegetação nativa" ou "% de área
#' agrícola" para qualquer município, UF e ano ou período.
#'
#' Por baixo, chama [calcular_percentual_municipal()] com `nivel = 4` e
#' depois agrupa.
#'
#' @param dados Saída de [baixar_solos()] (ou de
#'   [calcular_percentual_municipal()], se já tiver `area_total_ha`).
#' @param grupos Vetor nomeado ou (para grupos com várias classes) uma lista
#'   nomeada. Ex.: `c("Remanescente florestal" = "Forest")` ou
#'   `list("Vegetacao nativa" = c("Forest", "Herbaceous and Shrubby Vegetation"),
#'   "Agropecuaria" = "Farming")`. Use `list()` quando o grupo tiver mais de
#'   uma classe: em `c()`, nomes repetidos são alterados automaticamente para
#'   `Vegetacao nativa1`, `Vegetacao nativa2`. Se não tiver nome, o nome do
#'   grupo é a própria classe.
#' @param coluna Coluna usada para escolher as classes: `"class_level_1"` a
#'   `"class_level_4"`, `"classe"`, `"classe_pt"` (nomes em português) etc.
#' @param ano,periodo,uf,cod_municipio,municipio,ano_malha,tolerancia,cache_dir,usar_cache,verbose
#'   Como em [calcular_percentual_municipal()]. `periodo` pode ser um vetor
#'   de anos ou `c(primeiro, ultimo)`.
#' @return `tibble` com `tema`, `variavel`, `cod_municipio`, `municipio`,
#'   `uf`, `ano`, `grupo`, `area_ha`, `area_total_ha`, `pct_area_municipio`,
#'   `n_classes`, `auditoria` e `situacao`.
#' @export
#' @examples
#' \donttest{
#' rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
#'                    arquivos = system.file("extdata", "rj_cobertura_30m_col11.xlsx",
#'                                           package = "solosR"), verbose = FALSE)
#' g <- calcular_percentual_grupo(rj, ano = 2020, grupos = list(
#'   "Remanescente florestal" = "Forest",
#'   "Vegetacao nativa" = c("Forest", "Herbaceous and Shrubby Vegetation"),
#'   "Agropecuaria" = "Farming"))
#' head(g)
#' }
calcular_percentual_grupo <- function(dados, grupos, coluna = "class_level_1",
                                      ano = NULL, periodo = NULL, uf = NULL,
                                      cod_municipio = NULL, municipio = NULL,
                                      ano_malha = NULL, tolerancia = 2,
                                      cache_dir = NULL, usar_cache = TRUE,
                                      verbose = TRUE) {
  respeitar_verbose(verbose)
  if (missing(grupos) || !length(grupos)) {
    erro("solosR_arg", "Informe `grupos` (ex.: c(\"Remanescente florestal\" = \"Forest\")).")
  }
  if (!is.list(grupos)) {
    n_grupos <- names(grupos)
    if (is.null(n_grupos)) {
      grupos <- as.list(grupos)
    } else {
      # vetor nomeado com vários valores por grupo (ex.: c(A = "x", A = "y"))
      nomes_unicos <- unique(n_grupos)
      grupos <- stats::setNames(
        lapply(nomes_unicos, function(k) unname(grupos[n_grupos == k])),
        nomes_unicos)
    }
  }
  grupos <- lapply(grupos, as.character)
  nms <- names(grupos) %||% rep("", length(grupos))
  vazio <- is.na(nms) | nms == ""
  nms[vazio] <- vapply(grupos[vazio], paste, character(1), collapse = " + ")
  names(grupos) <- nms

  # tabela já calculada por calcular_percentual_municipal() (tem auditoria)
  ja_calculado <- all(c("pct_area_municipio", "area_total_ha", "auditoria", "situacao") %in%
                        names(dados))
  tem_filtro <- !is.null(cod_municipio) || !is.null(municipio) || !is.null(uf) || !is.null(ano) ||
    !is.null(periodo)
  pct <- if (!ja_calculado) {
    calcular_percentual_municipal(dados, ano = ano, periodo = periodo, uf = uf,
                                  cod_municipio = cod_municipio, municipio = municipio,
                                  nivel = 4, ano_malha = ano_malha,
                                  tolerancia = tolerancia, cache_dir = cache_dir,
                                  usar_cache = usar_cache, verbose = verbose)
  } else if (tem_filtro) {
    # dados já vieram de calcular_percentual_municipal(): só recorta
    if (!is.null(periodo)) {
      periodo <- as.integer(periodo)
      if (length(periodo) == 2L) periodo <- seq(periodo[1], periodo[2])
      ano <- unique(c(ano, periodo))
    }
    filtrar_dados(dados, ano = ano, uf = uf, cod_municipio = cod_municipio,
                  municipio = municipio)
  } else {
    dados
  }
  if (nrow(pct) == 0) {
    return(tibble::tibble(area_ha = numeric(0), pct_area_municipio = numeric(0)))
  }
  if (!coluna %in% names(pct)) {
    erro("solosR_schema", paste0("Coluna `", coluna, "` ausente. Dispon\u00edveis: ",
                                 paste(grep("^(class_|classe)", names(pct), value = TRUE),
                                       collapse = ", "), "."))
  }
  todos <- unique(unlist(grupos, use.names = FALSE))
  ausentes <- setdiff(todos, unique(pct[[coluna]]))
  if (length(ausentes)) {
    aviso(paste0("Classes n\u00e3o encontradas em `", coluna, "`: ",
                 paste(ausentes, collapse = ", "), "."),
          class = "solosR_grupo_ausente")
  }

  etapa(4, 4, NULL, "agrupando ", length(grupos), " grupo(s) de classes")
  chave_linha <- c("tema", "variavel", "cod_municipio", "ano")
  base <- unique(as.data.frame(pct[, c(chave_linha, "municipio", "uf", "area_total_ha",
                                      "auditoria", "situacao")]))
  chave_base <- paste(base$tema, base$variavel, base$cod_municipio, base$ano, sep = "\r")
  res <- lapply(names(grupos), function(g) {
    d <- as.data.frame(pct[pct[[coluna]] %in% grupos[[g]],
                           c(chave_linha, coluna, "area_ha")])
    out <- base
    out$grupo <- g
    if (nrow(d) == 0) {
      out$area_ha <- 0
      out$n_classes <- 0L
      return(out)
    }
    k <- paste(d$tema, d$variavel, d$cod_municipio, d$ano, sep = "\r")
    area <- tapply(d$area_ha, k, FUN = function(x) sum(x, na.rm = TRUE))
    ncls <- tapply(d[[coluna]], k, FUN = function(x) length(unique(x)))
    out$area_ha <- unname(area[chave_base])
    out$area_ha[is.na(out$area_ha)] <- 0
    out$n_classes <- as.integer(unname(ncls[chave_base]))
    out$n_classes[is.na(out$n_classes)] <- 0L
    out
  })
  res <- do.call(rbind, res)
  res$pct_area_municipio <- 100 * res$area_ha / res$area_total_ha
  ordem <- order(res$cod_municipio, res$ano, match(res$grupo, names(grupos)))
  res <- res[ordem, c("tema", "variavel", "cod_municipio", "municipio", "uf", "ano",
                      "grupo", "area_ha", "area_total_ha", "pct_area_municipio",
                      "n_classes", "auditoria", "situacao")]
  row.names(res) <- NULL
  tibble::as_tibble(res)
}
