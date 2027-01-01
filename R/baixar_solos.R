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
#' @param cod_municipio Código(s) IBGE de 7 dígitos (um ou vários).
#' @param municipio Nome(s) do(s) município(s), um ou vários (ex.:
#'   `c("Paraty", "Angra dos Reis")`). Acentos, maiúsculas/minúsculas e o
#'   sufixo `" - UF"` são ignorados. Um nome parcial só é aceito se for
#'   inequívoco (ex.: `"Cachoeiras"` -> Cachoeiras de Macacu); se for
#'   ambíguo, o pacote avisa e pede o nome completo ou o código. Nomes não
#'   encontrados geram um aviso (classe `"solosR_municipio_ausente"`).
#'   Pode ser combinado com `cod_municipio`: vale a união (todos os
#'   municípios pedidos). O recorte é aplicado depois da leitura da tabela.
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
#' @param percentual Se `TRUE` (padrão), a tabela volta com `area_ha` (área
#'   da classe no município), `area_total_ha` (área total do município, malha
#'   do IBGE/geobr em EPSG:5880) e `pct_area_municipio` (100 * `area_ha` /
#'   `area_total_ha`). Assim, `baixar_solos(...)` já entrega a tabela
#'   pronta, sem precisar chamar [calcular_percentual_municipal()]. Com
#'   `FALSE`, volta só `valor_ha`.
#' @param nivel Agrega as classes da hierarquia do MapBiomas em um nível
#'   (`0` a `4`, colunas `class_level_0`..`class_level_4`) ou `"total"`:
#'
#'   * `NULL` (padrão): tabela original, uma linha por classe mais fina;
#'   * `0` a `4`: uma linha por município, ano e classe do nível, com
#'     `valor_ha` somando todas as classes mais finas daquele grupo (ex.:
#'     `nivel = 1` devolve Forest, Farming, Water... com o total de cada um)
#'     e `n_classes` (quantas classes finas foram somadas);
#'   * `"total"`: uma linha por município e ano, com todas as classes
#'     somadas (`classe = "Total"`). Para o RJ, 92 linhas.
#'
#'   Variáveis sem hierarquia (ex.: fogo por classe) devolvem um aviso e a
#'   tabela sem agregar. Funciona junto com `percentual = TRUE`.
#' @param verbose Mostra o andamento por etapa (preparo, download/cache,
#'   leitura e padronização, filtro do recorte), com tamanho e tempo do
#'   download. `FALSE` silencia tudo.
#' @param cache_dir Diretório de cache.
#' @return `tibble` com `fonte_id`, `tema`, `variavel`, `colecao`,
#'   `cod_municipio`, `municipio`, `uf`, `nome_uf`, `bioma`, `ano`,
#'   `valor_ha`, `area_ha`, `classe_id`, `classe`, `classe_pt`, `n_classes`
#'   (só com `nivel`), as colunas de
#'   classe e, com `percentual = TRUE`, `area_total_ha` e
#'   `pct_area_municipio` no fim.
#' @seealso [calcular_percentual_municipal()], [atualizar_base_solos()].
#' @export
#' @examples
#' # Dados reais do RJ (arquivo pequeno embutido, extraído da Coleção 11)
#' arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
#' rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
#'                    arquivos = arq, verbose = FALSE)
#' names(rj)
#'
#' # Uma linha por município (92 no RJ), com todas as classes somadas
#' rj_total <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
#'                          arquivos = arq, nivel = "total", verbose = FALSE)
#' nrow(rj_total)
#' rj_total[, c("municipio", "n_classes", "valor_ha", "area_total_ha",
#'              "pct_area_municipio")]
#'
#' # Por grupo (Forest, Farming, Water...), uma linha por município e grupo
#' rj_grupo <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
#'                          arquivos = arq, nivel = 1, verbose = FALSE)
#' head(rj_grupo[, c("municipio", "class_level_1", "valor_ha",
#'                   "pct_area_municipio")], 10)
#'
#' # Um município, todos os grupos (Paraty, 2020)
#' paraty <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
#'                        municipio = "Paraty", arquivos = arq, nivel = 1,
#'                        verbose = FALSE)
#' paraty[, c("classe", "valor_ha", "pct_area_municipio")]
#'
#' # Níveis 0 (Natural/Antropic) e 2 (Formação Florestal, Pastagem...)
#' resumir_nivel <- function(n) nrow(baixar_solos(variavel = "cobertura_30m",
#'                              uf = "RJ", ano = 2020, arquivos = arq,
#'                              nivel = n, verbose = FALSE))
#' vapply(c(0, 1, 2, 3, 4), resumir_nivel, integer(1))
#'
#' \donttest{
#' # Multi-ano: área de floresta por município, 2015 a 2020
#' floresta <- baixar_solos(variavel = "cobertura_30m", uf = "RJ",
#'                          periodo = 2015:2020, nivel = 1, verbose = FALSE)
#' floresta <- subset(floresta, classe == "Forest")
#' aggregate(pct_area_municipio ~ ano, floresta, mean)
#' # Download oficial (78 MB, cacheado), com verbose por etapa
#' rj2020 <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)
#' # Um ou vários municípios, por nome e/ou código
#' litoral <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
#'                         municipio = c("Paraty", "ANGRA DOS REIS", "3303302"))
#' }
baixar_solos <- function(variavel = NULL, tema = NULL, fonte = NULL,
                         ano = NULL, periodo = NULL,
                         uf = NULL, cod_municipio = NULL, municipio = NULL,
                         formato = c("tibble", "sf", "arrow"),
                         srid = 4674L, usar_cache = TRUE, sobrescrever = FALSE,
                         arquivos = NULL, nao_tabular = c("aviso", "erro"),
                         percentual = TRUE, nivel = NULL, verbose = TRUE,
                         cache_dir = NULL) {
  formato <- match.arg(formato)
  nao_tabular <- match.arg(nao_tabular)
  fonte_arg <- fonte %||% variavel
  if (is.null(fonte_arg) && is.null(tema)) {
    erro("solosR_arg", "Informe `variavel` (ou `tema`) para saber o que baixar. Veja listar_variaveis_solos().")
  }
  respeitar_verbose(verbose)
  anos <- resolver_periodo(ano, periodo)
  ufs <- if (is.null(uf)) NULL else unique(normalizar_uf(uf))
  recorte <- resolver_recorte(cod_municipio, municipio, uf = ufs)
  etapa(1, 5, NULL, "preparando o pedido: vari\u00e1vel(is), anos, UF e munic\u00edpios")
  if (length(anos)) info("Ano(s): ", paste(range(anos), collapse = "-"),
                         if (length(anos) > 2) paste0(" (", length(anos), " anos)") else "")
  if (!is.null(ufs)) info("UF: ", paste(ufs, collapse = ", "))
  if (!recorte_vazio(recorte)) {
    n_ped <- length(unique(c(recorte$cods, recorte$nomes)))
    mostra <- ""
    if (!is.null(recorte$nomes)) {
      r <- recorte$rotulos
      mostra <- paste0(" (", paste(utils::head(r, 10), collapse = ", "),
                       if (length(r) > 10) ", ..." else "", ")")
    }
    info("Munic\u00edpios pedidos: ", n_ped, mostra)
  }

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
  info("Fonte(s) a processar: ", paste(tab$id, collapse = ", "))
  info("Cache: ", cache_dir, if (isTRUE(usar_cache)) " (usar_cache = TRUE)" else "")
  barra <- barra_progresso(nrow(tab), "Lendo tabelas do MapBiomas")
  on.exit(barra$fim(), add = TRUE)
  n_fontes <- nrow(tab)
  rotulo_de <- function(i) if (n_fontes > 1) {
    sprintf("%s, %d/%d", tab$id[i], i, n_fontes)
  } else tab$id[i]
  lista <- ler_fontes(tab, cache_dir, arquivos, usar_cache, sobrescrever,
                      verbose = verbose, rotulo_de = rotulo_de, recorte = recorte,
                      ufs = ufs)
  lista <- lapply(seq_len(n_fontes), function(i) {
    barra$inc()
    rot <- rotulo_de(i)
    d <- lista[[i]]
    n0 <- nrow(d)
    d <- filtrar_estatisticos(d, anos = anos, ufs = ufs, recorte = recorte,
                              fonte = tab$id[i])
    if (isTRUE(verbose)) {
      etapa(4, 5, rot, "aplicando o recorte: ", fmt_num(n0, 0), " -> ", fmt_num(nrow(d), 0),
            " linhas, ", fmt_num(length(unique(d$cod_municipio)), 0), " munic\u00edpio(s), ",
            "ano(s) ", if (nrow(d)) paste(range(d$ano), collapse = "-") else "nenhum")
    }
    d
  })
  out <- do.call(rbind, lista)
  rownames(out) <- NULL
  out <- tibble::as_tibble(out)
  nv <- resolver_nivel(nivel)
  if (!is.null(nv) && nrow(out)) {
    n0 <- nrow(out)
    out <- tibble::as_tibble(agregar_nivel(out, nv))
    if (isTRUE(verbose)) {
      if (nv == 5L) {
        info("Soma de todas as classes por munic\u00edpio: ", fmt_num(n0, 0), " -> ",
             fmt_num(nrow(out), 0), " linha(s), 1 por munic\u00edpio e ano")
      } else {
        info("Agrupado em `class_level_", nv, "`: ", fmt_num(n0, 0), " -> ",
             fmt_num(nrow(out), 0), " linha(s), ", fmt_num(length(unique(out$classe)), 0),
             " classe(s) no n\u00edvel")
      }
    }
  }
  if (isTRUE(percentual) && nrow(out)) {
    out <- adicionar_percentual(out, cache_dir = cache_dir, usar_cache = usar_cache,
                                verbose = verbose)
  }
  if (isTRUE(verbose)) {
    if (!nrow(out)) {
      aviso("Nenhuma linha sobrou com esse recorte. Confira `ano`, `uf` e os munic\u00edpios.",
            class = "solosR_vazio")
    } else {
      info("Pronto: ", fmt_num(nrow(out), 0), " linhas, ",
           fmt_num(length(unique(out$cod_municipio)), 0), " munic\u00edpio(s).")
    }
  }

  if (formato == "sf") {
    if (isTRUE(verbose)) info("Juntando a geometria dos munic\u00edpios (geobr, EPSG:", srid, ") ...")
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
                      arquivo = NULL, verbose = TRUE, rotulo = f$id,
                      recorte = NULL, ufs = NULL) {
  padronizado <- caminho_padronizado(cache_dir, f, recorte, ufs)
  if (is.na(arquivo %||% NA_character_) && isTRUE(usar_cache) && file.exists(padronizado) && !isTRUE(sobrescrever)) {
    etapa(2, 5, rotulo, "tabela padronizada j\u00e1 est\u00e1 no cache (", basename(padronizado),
          "; use sobrescrever = TRUE para baixar de novo)")
    return(readRDS(padronizado))
  }
  l <- ler_fonte_dados(f, cache_dir, sobrescrever = sobrescrever,
                       usar_cache = usar_cache, arquivo = arquivo,
                       verbose = verbose, rotulo = rotulo, recorte = recorte,
                       ufs = ufs)
  registrar_fonte(f, cache_dir, l, arquivo)
  l$d
}

# Parte "cara" do ler_fonte (download + leitura + padronização), sem gravar
# nada: pode rodar em paralelo (workers) e a gravação fica no processo
# principal.
ler_fonte_dados <- function(f, cache_dir, sobrescrever = FALSE, usar_cache = TRUE,
                            arquivo = NULL, verbose = TRUE, rotulo = f$id,
                            recorte = NULL, ufs = NULL) {
  etapa(2, 5, rotulo, "obtendo o arquivo oficial do MapBiomas (download ou cache)")
  p <- obter_planilha(f, cache_dir, sobrescrever = sobrescrever,
                      usar_cache = usar_cache, arquivo = arquivo, verbose = verbose)
  aba <- escolher_aba(readxl::excel_sheets(p$planilha))
  etapa(3, 5, rotulo, "lendo a aba \u201c", aba, "\u201d e padronizando c\u00f3digo, ano e classes")
  t0 <- Sys.time()
  lida <- ler_planilha(p$planilha)
  d <- padronizar_tabela(lida$df, f, recorte = recorte, ufs = ufs)
  etapa(3, 5, rotulo, "padronizado em ", fmt_num(as.numeric(Sys.time() - t0, units = "secs"), 1),
        " s: ", fmt_num(nrow(d), 0), " linhas, ",
        fmt_num(length(unique(d$cod_municipio)), 0), " munic\u00edpio(s), anos ",
        paste(range(d$ano, na.rm = TRUE), collapse = "-"))
  list(planilha = p$planilha, d = d)
}

# Grava o RDS padronizado e registra no catálogo/log do cache.
registrar_fonte <- function(f, cache_dir, l, arquivo = NULL,
                            recorte = NULL, ufs = NULL) {
  padronizado <- caminho_padronizado(cache_dir, f, recorte, ufs)
  d <- l$d
  if (is.na(arquivo %||% NA_character_)) {
    dir.create(dirname(padronizado), recursive = TRUE, showWarnings = FALSE)
    saveRDS(d, padronizado)
    if (basename(padronizado) == "padronizado.rds") {
      gravar_catalogo(cache_dir, f$id, l$planilha, f$url, n_linhas = nrow(d),
                      n_municipios = length(unique(d$cod_municipio)),
                      ano_inicio = min(d$ano, na.rm = TRUE),
                      ano_fim = max(d$ano, na.rm = TRUE), origem = "download")
    }
    registrar_atualizacao(cache_dir, f$id, f$url, l$planilha, n_linhas = nrow(d),
                          origem = "download")
  } else {
    registrar_atualizacao(cache_dir, f$id, f$url, arquivo, n_linhas = nrow(d),
                          origem = "manual")
  }
  invisible(NULL)
}

# Fontes que ainda precisam ser lidas (sem RDS padronizado no cache).
fontes_pendentes <- function(tab, cache_dir, arquivos, usar_cache, sobrescrever,
                             recorte = NULL, ufs = NULL) {
  pads <- vapply(seq_len(nrow(tab)), function(i) {
    caminho_padronizado(cache_dir, tab[i, ], recorte, ufs)
  }, character(1))
  is.na(arquivos) & !(isTRUE(usar_cache) & !isTRUE(sobrescrever) & file.exists(pads))
}

# RDS padronizado por recorte: o completo fica em padronizado.rds; recortes
# (UF/municípios) em recortes/<hash>.rds, para nunca servir dado de uma UF
# para outra.
chave_recorte <- function(recorte = NULL, ufs = NULL) {
  if (recorte_vazio(recorte) && is.null(ufs)) return("todos")
  itens <- c(if (!is.null(ufs)) paste0("uf:", sort(ufs)),
             if (!is.null(recorte$cods)) paste0("cod:", sort(as.character(recorte$cods))),
             if (!is.null(recorte$nomes)) paste0("nome:", sort(recorte$nomes)))
  paste0("recorte_", substr(rlang::hash(paste(itens, collapse = "|")), 1, 12))
}

caminho_padronizado <- function(cache_dir, f, recorte = NULL, ufs = NULL) {
  k <- chave_recorte(recorte, ufs)
  if (identical(k, "todos")) {
    file.path(caminho_planilha(cache_dir, f), "padronizado.rds")
  } else {
    file.path(caminho_planilha(cache_dir, f), "recortes", paste0(k, ".rds"))
  }
}

# Lê (e grava) várias fontes; com 2+ fontes, lê em paralelo (fork no
# Linux/macOS). `options(solosR.cores = N)` controla o número de processos.
ler_fontes <- function(tab, cache_dir, arquivos, usar_cache, sobrescrever,
                       verbose, rotulo_de, recorte = NULL, ufs = NULL) {
  n <- nrow(tab)
  pend <- which(fontes_pendentes(tab, cache_dir, arquivos, usar_cache, sobrescrever,
                                 recorte, ufs))
  cores <- max(1L, min(as.integer(getOption("solosR.cores", 2L)), length(pend)))
  paralelo <- cores > 1L && length(pend) > 1L && .Platform$OS.type != "windows"
  if (length(pend) > 1L) {
    baixar_varios(tab[pend, , drop = FALSE], cache_dir, sobrescrever = sobrescrever,
                  usar_cache = usar_cache, verbose = verbose)
  }
  if (isTRUE(verbose) && paralelo) {
    info("Lendo ", length(pend), " tabela(s) em paralelo (", cores, " processos; ",
         "options(solosR.cores = 1) desativa)")
  }
  out <- vector("list", n)
  if (length(pend)) {
    res <- if (paralelo) {
      parallel::mclapply(pend, function(i) {
        tryCatch(ler_fonte_dados(tab[i, ], cache_dir, sobrescrever, usar_cache,
                                 arquivos[i], verbose = FALSE, rotulo = rotulo_de(i),
                                 recorte = recorte, ufs = ufs),
                 error = function(e) e)
      }, mc.cores = cores, mc.preschedule = FALSE)
    } else {
      lapply(pend, function(i) {
        tryCatch(ler_fonte_dados(tab[i, ], cache_dir, sobrescrever, usar_cache,
                                 arquivos[i], verbose = verbose, rotulo = rotulo_de(i),
                                 recorte = recorte, ufs = ufs),
                 error = function(e) e)
      })
    }
    for (k in seq_along(pend)) {
      i <- pend[k]
      if (inherits(res[[k]], "error")) out[[i]] <- res[[k]] else {
        registrar_fonte(tab[i, ], cache_dir, res[[k]], arquivos[i], recorte, ufs)
        out[[i]] <- res[[k]]$d
      }
    }
  }
  lapply(seq_len(n), function(i) {
    if (!is.null(out[[i]])) return(out[[i]])
    ler_fonte(tab[i, ], cache_dir, sobrescrever = sobrescrever, usar_cache = usar_cache,
              arquivo = arquivos[i], verbose = verbose, rotulo = rotulo_de(i),
              recorte = recorte, ufs = ufs)
  })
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

filtrar_estatisticos <- function(d, anos = NULL, ufs = NULL, cods = NULL,
                                 recorte = NULL, fonte = NULL) {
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
  if (!is.null(recorte)) d <- recortar_municipios(d, recorte, fonte = fonte)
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

# Junta `area_total_ha` (malha geobr em EPSG:5880) e `pct_area_municipio`
# a cada linha, por município. Divisão por zero/NA vira NA, não erro.
adicionar_percentual <- function(out, cache_dir = NULL, usar_cache = TRUE,
                                 verbose = TRUE) {
  etapa(5, 5, NULL, "somando a \u00e1rea total do munic\u00edpio (IBGE/geobr, EPSG:5880) ",
        "para calcular pct_area_municipio")
  cods <- unique(as.character(out$cod_municipio))
  area <- area_dos_codigos(cods, dados = out, cache_dir = cache_dir,
                           usar_cache = usar_cache)
  tot <- stats::setNames(as.numeric(area$area_geobr_ha), area$cod_municipio)
  out$area_total_ha <- unname(tot[as.character(out$cod_municipio)])
  out$area_total_ha[!is.na(out$area_total_ha) & out$area_total_ha <= 0] <- NA_real_
  out$pct_area_municipio <- 100 * as.numeric(out$valor_ha) / out$area_total_ha
  sem <- unique(out$municipio[is.na(out$area_total_ha)])
  if (length(sem)) {
    aviso(c("{length(sem)} munic\u00edpio(s) sem \u00e1rea na malha do geobr: ",
            "{paste(utils::head(sem, 5), collapse = ', ')}. ",
            "`area_total_ha` e `pct_area_municipio` ficam `NA`."),
          class = "solosR_sem_malha")
  }
  acima <- !is.na(out$pct_area_municipio) & out$pct_area_municipio > 100
  if (any(acima)) {
    aviso(c("H\u00e1 linhas com pct_area_municipio > 100% ({sum(acima)}). Isso pode ",
            "indicar uma tabela que n\u00e3o soma categorias exclusivas ",
            "(ex.: classes em n\u00edveis diferentes), ou ser s\u00f3 diferen\u00e7a ",
            "entre a malha do geobr e a \u00e1rea considerada pelo MapBiomas ",
            "(comum em munic\u00edpios litor\u00e2neos, poucos % a mais). Veja ",
            "`classe` e a auditoria de calcular_percentual_municipal()."),
          class = "solosR_pct_acima")
  }
  out <- out[, c(setdiff(names(out), c("area_total_ha", "pct_area_municipio")),
                 "area_total_ha", "pct_area_municipio"), drop = FALSE]
  # area_ha: mesma coisa que valor_ha, com o nome usado na documentação
  pos <- match("valor_ha", names(out))
  out$area_ha <- out$valor_ha
  out <- out[, append(setdiff(names(out), "area_ha"), "area_ha", after = pos),
             drop = FALSE]
  tibble::as_tibble(out)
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
#' @param verbose Mostra o andamento por etapa (download em paralelo,
#'   leitura e padronização). `FALSE` silencia tudo.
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
  on.exit(barra$fim(), add = TRUE)
  rotulo_de <- function(i) if (nrow(cat) > 1) {
    sprintf("%s, %d/%d", cat$id[i], i, nrow(cat))
  } else cat$id[i]
  # Download e leitura em paralelo (veja ler_fontes()).
  ler_fontes(cat, cache_dir, arquivos = rep(NA_character_, nrow(cat)),
             usar_cache = !forcar, sobrescrever = forcar,
             verbose = verbose, rotulo_de = rotulo_de)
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
