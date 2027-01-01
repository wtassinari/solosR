# Funções principais --------------------------------------------------------

#' Lista os temas (eixos) do MapBiomas disponíveis no solosR
#'
#' @param com_tabela Se `TRUE`, mostra apenas temas com tabela municipal
#'   tabular (baixável com [baixar_solos()]).
#' @return `tibble` com `tema`, `titulo`, `descricao`, `n_variaveis`,
#'   `n_estavel`, `n_raster_externo`, `n_beta` e `tem_tabela_municipal`.
#' @export
#' @examples
#' listar_temas_solos()
listar_temas_solos <- function(com_tabela = FALSE) {
  t <- catalogo_temas()
  f <- catalogo_fontes()
  t$n_variaveis <- vapply(t$tema, function(x) sum(f$tema == x), integer(1))
  t$n_estavel <- vapply(t$tema, function(x) sum(f$tema == x & f$status == "estavel"), integer(1))
  t$n_raster_externo <- vapply(t$tema, function(x) sum(f$tema == x & f$status == "raster_externo"), integer(1))
  t$n_beta <- vapply(t$tema, function(x) sum(f$tema == x & f$status == "beta"), integer(1))
  t$tem_tabela_municipal <- t$n_estavel > 0
  if (isTRUE(com_tabela)) t <- t[t$tem_tabela_municipal, , drop = FALSE]
  tibble::as_tibble(t)
}

#' Lista as variáveis do MapBiomas no catálogo do solosR
#'
#' O `status` informa com honestidade o que dá para baixar como tabela
#' municipal:
#'
#' * `"estavel"`: estatística municipal oficial (xlsx/xlsm). É baixada e
#'   padronizada por [baixar_solos()].
#' * `"raster_externo"`: só existe como raster/GeoTIFF, asset do Google
#'   Earth Engine ou repositório próprio (SoilData, CarbonData). A coluna
#'   `rota` diz como acessar.
#' * `"beta"`: produto publicado pelo MapBiomas como versão preliminar
#'   (raster/GEE, sem tabela municipal).
#'
#' @param tema Tema (id ou nome, ex.: `"fogo"`, `"Água"`).
#' @param status `"estavel"`, `"raster_externo"`, `"beta"` ou `NULL`.
#' @param tabular_se_nao `"informe"` (padrão) mostra todas; `"remove"`
#'   esconde as que não têm tabela municipal.
#' @return `tibble` com `fonte_id`, `variavel`, `tema`, `titulo`, `colecao`,
#'   `status`, `tipo_fonte`, `anos`, `layout`, `url` e `rota`.
#' @export
#' @examples
#' listar_variaveis_solos(tema = "fogo")
#' subset(listar_variaveis_solos(), status == "estavel")[, c("variavel", "anos")]
listar_variaveis_solos <- function(tema = NULL, status = NULL,
                                   tabular_se_nao = c("informe", "remove")) {
  tabular_se_nao <- match.arg(tabular_se_nao)
  f <- catalogo_fontes()
  if (!is.null(tema)) {
    t <- catalogo_temas()
    ok <- t$tema %in% tema | chave_texto(t$titulo) %in% chave_texto(tema) |
      t$tema %in% chave_texto(tema)
    f <- f[f$tema %in% t$tema[ok], , drop = FALSE]
  }
  if (!is.null(status)) {
    status <- as.character(status)
    f <- f[f$status %in% status, , drop = FALSE]
  }
  if (tabular_se_nao == "remove") f <- f[f$status == "estavel", , drop = FALSE]
  f$anos <- ifelse(is.na(f$ano_inicio), NA_character_,
                   paste0(f$ano_inicio, "-", f$ano_fim))
  out <- f[, c("id", "variavel", "tema", "titulo", "colecao", "status", "tipo",
               "anos", "layout", "url", "rota")]
  names(out)[1:2] <- c("fonte_id", "variavel")
  names(out)[7] <- "tipo_fonte"
  tibble::as_tibble(out)
}

#' Baixa, padroniza e filtra as estatísticas municipais do MapBiomas
#'
#' Baixa (se ainda não estiver no cache) as tabelas oficiais de estatísticas
#' do MapBiomas, converte de formato largo (uma coluna por ano) para longo,
#' padroniza o código do município (7 dígitos IBGE, com checagem de UF), o
#' ano e as classes, e aplica os filtros. Variáveis sem tabela municipal
#' (status `"raster_externo"` ou `"beta"`) não são inventadas: o pacote
#' informa a rota de acesso ou gera erro orientativo
#' (`nao_tabular = "erro"`).
#'
#' @param variavel Id ou alias da variável (ex.: `"cobertura_30m"`,
#'   `"desmatamento"`, `"queimada"`, `"agua"`). Aceita vetor.
#' @param tema Tema (ex.: `"cobertura_e_uso"`, `"fogo"`). Sem `variavel`,
#'   baixa todas as variáveis tabulares do tema.
#' @param fonte Alternativa a `variavel`: id ou alias da fonte. Útil para
#'   aliases que se confundem com nomes de argumento.
#' @param ano Ano(s) desejado(s) (ex.: `2020` ou `2015:2020`).
#' @param periodo Anos inicial e final: `c(inicio, fim)` ou `2015:2020`
#'   (usa o menor e o maior ano).
#' @param uf Sigla, nome ou código da UF (ex.: `"RJ"`, `"33"`).
#' @param cod_municipio Código(s) IBGE de 7 dígitos.
#' @param formato `"tibble"` (padrão), `"sf"` (tibble com geometria do
#'   município, EPSG:4674) ou `"arrow"` (grava Parquet no cache e devolve o
#'   `tibble` com o atributo `"arquivo"`).
#' @param srid Sistema de referência da geometria quando `formato = "sf"`.
#' @param usar_cache Usa os arquivos já baixados.
#' @param sobrescrever Baixa de novo mesmo que exista no cache.
#' @param arquivos Arquivo(s) baixados manualmente (xlsx/xlsm/zip). Ordem igual
#'   à das fontes resolvidas; com uma única fonte, um caminho. Necessário
#'   quando o download automático está bloqueado.
#' @param nao_tabular `"aviso"` (padrão) informa e ignora variáveis sem
#'   tabela; `"erro"` interrompe.
#' @param verbose Mostra mensagens.
#' @param cache_dir Diretório de cache.
#' @return `tibble` com `fonte_id`, `tema`, `variavel`, `colecao`,
#'   `cod_municipio`, `municipio`, `uf`, `nome_uf`, `bioma`, `ano`,
#'   `valor_ha`, `classe_id`, `classe`, `classe_pt` e as colunas de classe.
#' @seealso [calcular_percentual_municipal()], [atualizar_base_solos()].
#' @export
#' @examples
#' # Dados reais do RJ (arquivo pequeno embutido, extraído da Coleção 11)
#' arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
#' rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
#'                    arquivos = arq, verbose = FALSE)
#' names(rj)
#' \donttest{
#' # Download oficial (78 MB, cacheado)
#' rj2020 <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)
#' }
baixar_solos <- function(variavel = NULL, tema = NULL, fonte = NULL,
                         ano = NULL, periodo = NULL,
                         uf = NULL, cod_municipio = NULL,
                         formato = c("tibble", "sf", "arrow"),
                         srid = 4674L, usar_cache = TRUE, sobrescrever = FALSE,
                         arquivos = NULL, nao_tabular = c("aviso", "erro"),
                         verbose = TRUE, cache_dir = NULL) {
  formato <- match.arg(formato)
  nao_tabular <- match.arg(nao_tabular)
  fonte_arg <- fonte %||% variavel
  if (is.null(fonte_arg) && is.null(tema)) {
    erro("solosR_arg", "Informe `variavel` (ou `tema`) para saber o que baixar. Veja listar_variaveis_solos().")
  }
  anos <- resolver_periodo(ano, periodo)
  ufs <- if (is.null(uf)) NULL else unique(normalizar_uf(uf))
  cods <- if (is.null(cod_municipio)) NULL else
    padronizar_cod_municipio(cod_municipio, uf_esperada = ufs, origem = "cod_municipio")

  cat <- resolver_variavel(tema = tema, fonte = fonte_arg)
  tab <- cat[cat$status == "estavel", , drop = FALSE]
  raster <- cat[cat$status != "estavel", , drop = FALSE]
  if (nrow(raster)) {
    if (nao_tabular == "erro") {
      obter_bruto(raster[1, ], diretorio_cache_solos(cache_dir))  # gera erro orientativo
    }
    for (i in seq_len(nrow(raster))) {
      if (isTRUE(verbose)) info_nao_tabular(raster[i, ])
    }
  }
  if (nrow(tab) == 0) {
    info("Nenhuma vari\u00e1vel tabular para baixar. Use verificar_fontes_solos() e a `rota` indicada.")
    return(tibble::as_tibble(catalogo_vazio()))
  }

  cache_dir <- diretorio_cache_solos(cache_dir)
  arquivos <- normalizar_arquivos(arquivos, nrow(tab))
  barra <- barra_progresso(nrow(tab), "Lendo tabelas do MapBiomas")
  on.exit(barra$fim(), add = TRUE)
  lista <- lapply(seq_len(nrow(tab)), function(i) {
    f <- tab[i, ]
    barra$inc()
    d <- ler_fonte(f, cache_dir, sobrescrever = sobrescrever, usar_cache = usar_cache,
                   arquivo = arquivos[i], verbose = verbose)
    d <- filtrar_estatisticos(d, anos = anos, ufs = ufs, cods = cods)
    d
  })
  out <- do.call(rbind, lista)
  rownames(out) <- NULL
  out <- tibble::as_tibble(out)

  if (formato == "sf") {
    out <- juntar_geometria(out, srid = srid, cache_dir = cache_dir, usar_cache = usar_cache)
  }
  if (formato == "arrow") {
    rlang::check_installed("arrow", reason = "para `formato = \"arrow\"`.")
    arq <- file.path(cache_dir, "parquet", sprintf("%s_%s.parquet",
                                                   paste(unique(out$fonte_id), collapse = "-"),
                                                   format(Sys.time(), "%Y%m%d%H%M%S")))
    arrow::write_parquet(sf::st_drop_geometry(out), arq)
    attr(out, "arquivo") <- arq
    info("Parquet gravado em ", arq)
  }
  out
}

# Lê (ou reaproveita) uma fonte padronizada, e registra no cache.
ler_fonte <- function(f, cache_dir, sobrescrever = FALSE, usar_cache = TRUE,
                      arquivo = NULL, verbose = TRUE) {
  padronizado <- file.path(caminho_planilha(cache_dir, f), "padronizado.rds")
  if (is.na(arquivo %||% NA_character_) && isTRUE(usar_cache) && file.exists(padronizado) && !isTRUE(sobrescrever)) {
    if (isTRUE(verbose)) info("Usando tabela padronizada em cache: ", f$id)
    return(readRDS(padronizado))
  }
  p <- obter_planilha(f, cache_dir, sobrescrever = sobrescrever,
                      usar_cache = usar_cache, arquivo = arquivo, verbose = verbose)
  if (isTRUE(verbose)) info("Lendo ", f$id, " (aba ", escolher_aba(readxl::excel_sheets(p$planilha)), ") ...")
  lida <- ler_planilha(p$planilha)
  d <- padronizar_tabela(lida$df, f)
  if (is.na(arquivo %||% NA_character_)) {
    dir.create(dirname(padronizado), recursive = TRUE, showWarnings = FALSE)
    saveRDS(d, padronizado)
    gravar_catalogo(cache_dir, f$id, p$planilha, f$url, n_linhas = nrow(d),
                    n_municipios = length(unique(d$cod_municipio)),
                    ano_inicio = min(d$ano, na.rm = TRUE),
                    ano_fim = max(d$ano, na.rm = TRUE), origem = "download")
    registrar_atualizacao(cache_dir, f$id, f$url, p$planilha, n_linhas = nrow(d),
                          origem = "download")
  } else {
    registrar_atualizacao(cache_dir, f$id, f$url, arquivo, n_linhas = nrow(d),
                          origem = "manual")
  }
  d
}

resolver_periodo <- function(ano, periodo) {
  if (!is.null(periodo)) {
    p <- suppressWarnings(as.integer(periodo))
    if (length(p) < 2 || anyNA(p)) {
      erro("solosR_arg", "`periodo` deve ter ao menos dois anos: c(inicio, fim) ou 2015:2020.")
    }
    return(seq.int(as.integer(min(periodo)), as.integer(max(periodo))))
  }
  if (is.null(ano)) return(NULL)
  a <- suppressWarnings(as.integer(ano))
  if (anyNA(a)) erro("solosR_arg", "`ano` deve ser inteiro (ex.: 2020 ou 2015:2020).")
  a
}

normalizar_arquivos <- function(arquivos, n) {
  if (is.null(arquivos)) return(rep(NA_character_, n))
  arquivos <- as.character(arquivos)
  if (length(arquivos) == 1) arquivos <- rep(arquivos, n)
  if (length(arquivos) != n) {
    erro("solosR_arg", sprintf("`arquivos` tem %d item(ns) para %d fonte(s).",
                               length(arquivos), n))
  }
  arquivos
}

filtrar_estatisticos <- function(d, anos = NULL, ufs = NULL, cods = NULL) {
  if (!is.null(anos)) {
    fora <- setdiff(anos, d$ano)
    if (length(fora) && length(fora) < length(anos)) {
      aviso(c("Ano(s) fora da s\u00e9rie de {unique(d$fonte_id)}: ",
              "{paste(fora, collapse = ', ')} (dispon\u00edvel: ",
              "{min(d$ano)}-{max(d$ano)})."), class = "solosR_ano_fora")
    }
    d <- d[d$ano %in% anos, , drop = FALSE]
  }
  if (!is.null(ufs)) d <- d[d$uf %in% ufs, , drop = FALSE]
  if (!is.null(cods)) d <- d[d$cod_municipio %in% cods[!is.na(cods)], , drop = FALSE]
  d
}

# Aviso de anos fora da s\u00e9rie fica em filtrar_estatisticos(), que conhece
# os anos realmente presentes na tabela (mais confi\u00e1vel que `ano_fim` do
# cat\u00e1logo).

catalogo_vazio <- function() {
  tibble::tibble(fonte_id = character(0), tema = character(0), variavel = character(0),
                 colecao = character(0), cod_municipio = character(0),
                 municipio = character(0), uf = character(0), nome_uf = character(0),
                 bioma = character(0), ano = integer(0), valor_ha = numeric(0),
                 classe_id = character(0), classe = character(0), classe_pt = character(0))
}

juntar_geometria <- function(out, srid = 4674L, cache_dir = NULL, usar_cache = TRUE) {
  rlang::check_installed(c("geobr", "sf"), reason = "para `formato = \"sf\"`.")
  ufs <- unique(out$uf)
  ufs <- ufs[!is.na(ufs)]
  geo <- lapply(ufs, function(u) {
    a <- obter_area_municipal(u, cache_dir = cache_dir, usar_cache = usar_cache,
                              geometria = TRUE)
    if (is.null(a$geometria)) {
      malha <- geobr::read_municipality(code_muni = u, showProgress = FALSE)
      a$geometria <- sf::st_geometry(malha)[match(a$cod_municipio, as.character(malha$code_muni))]
    }
    sf::st_sf(cod_municipio = a$cod_municipio,
              geometria = sf::st_sfc(a$geometria, crs = sf::st_crs(a$geometria)),
              stringsAsFactors = FALSE)
  })
  g <- do.call(rbind, lapply(geo, function(x) sf::st_transform(x, srid)))
  out$cod_municipio <- as.character(out$cod_municipio)
  m <- match(out$cod_municipio, g$cod_municipio)
  sf::st_sf(out, geometria = g$geometria[m], sf_column_name = "geometria")
}

#' Atualiza o banco local (cache) do solosR
#'
#' Baixa para o cache todas as tabelas tabulares (ou as selecionadas) e
#' registra a data de atualização em `atualizacoes.csv`. O que já está no
#' cache não é baixado de novo, a menos que `forcar = TRUE`. As tabelas do
#' MapBiomas são republicadas a cada coleção (e o arquivo ganha uma URL
#' nova); quando isso acontecer, use `forcar = TRUE` ou limpe o cache.
#'
#' @param variavel Id ou alias da(s) variável(is). `NULL` = todas as
#'   tabulares.
#' @param tema Tema (opcional).
#' @param ano Ano(s) desejados; usado só para relatar a cobertura do cache.
#' @param periodo Anos inicial e final (opcional).
#' @param forcar Baixa de novo o que já existe.
#' @param cache_dir Diretório de cache.
#' @param verbose Mostra mensagens.
#' @return Invisivelmente, `tibble` com as atualizações feitas nesta chamada
#'   (`data_atualizacao`, `fonte_id`, `url`, `arquivo`, `n_linhas`, `origem`).
#' @export
#' @examples
#' \donttest{
#' atualizar_base_solos(variavel = c("desmatamento", "vegetacao_secundaria"))
#' ultima_atualizacao_solos()
#' }
atualizar_base_solos <- function(variavel = NULL, tema = NULL, ano = NULL,
                                 periodo = NULL, forcar = FALSE, cache_dir = NULL,
                                 verbose = TRUE) {
  cache_dir <- diretorio_cache_solos(cache_dir)
  cat <- resolver_variavel(tema = tema, fonte = variavel)
  cat <- cat[cat$status == "estavel", , drop = FALSE]
  if (nrow(cat) == 0) {
    info("Nada a atualizar: as vari\u00e1veis pedidas n\u00e3o t\u00eam tabela municipal.")
    return(invisible(ler_atualizacoes(cache_dir)[0, , drop = FALSE]))
  }
  antes <- nrow(ler_atualizacoes(cache_dir))
  anos <- resolver_periodo(ano, periodo)
  barra <- barra_progresso(nrow(cat))
  for (i in seq_len(nrow(cat))) {
    ler_fonte(cat[i, ], cache_dir, sobrescrever = forcar, usar_cache = !forcar,
              verbose = verbose)
    barra$inc()
  }
  barra$fim()
  log <- ler_atualizacoes(cache_dir)
  tibble::as_tibble(log[seq_len(nrow(log)) > antes, , drop = FALSE])
}

#' Data da última atualização do cache do solosR
#'
#' @param fonte Id ou alias da fonte (opcional). `NULL` = qualquer fonte.
#' @param cache_dir Diretório de cache.
#' @return `Date` da última atualização (ou `NA` se o cache estiver vazio).
#' @export
#' @examples
#' ultima_atualizacao_solos(cache_dir = tempfile("cache"))  # NA
ultima_atualizacao_solos <- function(fonte = NULL, cache_dir = NULL) {
  cache_dir <- diretorio_cache_solos(cache_dir)
  log <- ler_atualizacoes(cache_dir)
  if (!is.null(fonte)) {
    ids <- resolver_variavel(fonte = fonte)$id
    log <- log[log$fonte_id %in% ids, , drop = FALSE]
  }
  if (!nrow(log)) return(as.Date(NA))
  as.Date(max(log$data_atualizacao))
}

#' Mostra o que está no cache local
#'
#' @param cache_dir Diretório de cache.
#' @return Invisivelmente, `tibble` com `fonte_id`, `n_linhas`, `n_municipios`,
#'   `ano_inicio`, `ano_fim`, `origem` e `data_atualizacao`.
#' @export
#' @examples
#' info_base_solos(cache_dir = tempfile("cache"))
info_base_solos <- function(cache_dir = NULL) {
  cache_dir <- diretorio_cache_solos(cache_dir)
  cat <- ler_catalogo(cache_dir)
  cat("\nCache do solosR:", cache_dir, "\n")
  if (nrow(cat) == 0) {
    cat("  (vazio) Use baixar_solos() ou atualizar_base_solos().\n")
    return(invisible(tibble::as_tibble(cat)))
  }
  for (i in seq_len(nrow(cat))) {
    cat(sprintf("  %-32s %10s linhas  %5s munic\u00edpios  %s-%s  (%s)\n",
                cat$fonte_id[i], fmt_num(cat$n_linhas[i], 0), fmt_num(cat$n_municipios[i], 0),
                cat$ano_inicio[i], cat$ano_fim[i],
                format(cat$data_atualizacao[i], "%Y-%m-%d %H:%M")))
  }
  invisible(tibble::as_tibble(cat))
}

#' Legenda das classes de cobertura e uso da terra (Coleção 11)
#'
#' Devolve a hierarquia oficial das classes (nível 0 = "Natural/Antrópico"
#' até nível 4 = classe detalhada), com os nomes em português e inglês, o
#' código de cor do mapa e uma breve explicação pensada para quem trabalha
#' com saúde: o que a classe é e como costuma ser usada como variável
#' contextual.
#'
#' @param nivel Nível hierárquico (0 a 4). Níveis baixos repetem classes.
#' @param classe_pt Filtrar por texto no nome em português (ex.: `"Lavoura"`).
#' @return `tibble` com `classe_id`, `cod_class_level_0..4`, `class_level_0..4`,
#'   `nome_pt`, `nome_en`, `cor_hex`, `uso_na_saude`.
#' @export
#' @examples
#' head(listar_classes_solos(nivel = 1))
listar_classes_solos <- function(nivel = 4L, classe_pt = NULL) {
  leg <- legenda_cobertura()
  nivel <- as.integer(nivel)
  if (is.na(nivel) || nivel < 0L || nivel > 4L) erro("solosR_arg", "`nivel` deve ser 0 a 4.")
  col <- if (nivel == 0) "class_level_0" else paste0("class_level_", nivel)
  out <- unique(leg[, c("classe_id", "cod_class_level_0", "class_level_0", "class_level_1",
                        "class_level_2", "class_level_3", "class_level_4",
                        "nome_pt", "nome_en", "cor_hex", "uso_na_saude")])
  if (nivel == 0) out <- out[, c("classe_id", "class_level_0", "class_level_1",
                                 "nome_pt", "nome_en", "cor_hex", "uso_na_saude")]
  if (!is.null(classe_pt)) {
    out <- out[grepl(classe_pt, out$nome_pt, ignore.case = TRUE), , drop = FALSE]
  }
  out <- out[order(as.numeric(out$classe_id)), , drop = FALSE]
  rownames(out) <- NULL
  tibble::as_tibble(out)
}
