# Catálogo de temas e variáveis do MapBiomas ------------------------------
#
# Fontes verificadas em 01/01/2027 na página oficial
# https://brasil.mapbiomas.org/downloads/estatisticas/ (tabelas de área em
# hectares por classe) e https://brasil.mapbiomas.org/downloads/assets-no-google-earth-engine/
# (assets do Google Earth Engine).
#
# Observações importantes (não invente rotas que o MapBiomas não publica):
# * Os arquivos "wp" ficam em brasil.mapbiomas.org/wp-content/uploads/... e
#   são publicados pela equipe MapBiomas a cada coleção. Os nomes incluem o
#   ano/mês da publicação (ex.: sites/3/2026/10/...). Quando o MapBiomas
#   republicar, basta atualizar `url` aqui (data-raw/atualizar_catalogo.R).
# * A tabela de cobertura 30m (biomas, estados e municípios) só existe no
#   Google Drive (pasta de 78 MB, um xlsx dentro de um zip). Baixamos com o
#   formulário de confirmação do Drive (ver baixar_drive()).
# * Os arquivos de fogo e água vêm em zip com um xlsm por recorte
#   territorial; usamos o de municípios.
# * data.mapbiomas.org (Dataverse) é a outra rota oficial (DOIs 10.58053/...).
#   No ambiente de desenvolvimento de 01/01/2027 o TLS falhou
#   (SSL_ERROR_SYSCALL). Está listado como `url_alt` para fallback manual.
# * Solo, carbono, atmosfera e risco climático NÃO têm tabela municipal
#   pública: existem como GeoTIFF/assets GEE (rotas abaixo) ou em
#   repositórios próprios (SoilData, CarbonData). Ficam com status
#   "raster_externo" ou "beta" e baixar_solos() devolve erro orientativo.

BASE_WP_MAPBIOMAS <- "https://brasil.mapbiomas.org/wp-content/uploads/sites/3/"
BASE_GEE_SCRIPTS_SOLO <- "users/taciaraz/mapbiomas_soil_access_data"

# Colunas do catálogo de fontes:
# id, tema, variavel, titulo, colecao, tipo (xlsx_wp | zip_wp | drive |
# dataverse | gee | web), url, url_alt, padrao_arquivo (regex do arquivo
# dentro do zip), layout (como padronizar), ano_inicio, ano_fim, status
# (estavel | raster_externo | beta), rota (texto explicativo), aliases.
catalogo_fontes <- function() {
  u <- function(p) paste0(BASE_WP_MAPBIOMAS, p)
  g <- function(p, ...) paste0("Google Earth Engine - ", p, ...)
  f <- data.frame(
    id = c(
      "cobertura_30m", "desmatamento", "vegetacao_secundaria",
      "idade_vegetacao_secundaria", "mineracao", "irrigacao",
      "agricultura_segunda_safra", "frequencia_cultivos_anual",
      "frequencia_cultivos_media",
      "cobertura_10m", "pastagem_idade", "pastagem_vigor", "areas_urbanizadas",
      "infraestrutura",
      "area_queimada_cobertura", "area_queimada_mensal", "fogo_severidade",
      "fogo_tamanho_cicatriz", "fogo_tempo_desde",
      "superficie_agua", "agua_corpos_hidricos", "agua_frequencia",
      "agua_tempo_permanencia", "agua_tempo_desde_ultima",
      "degradacao_fragmentacao", "degradacao_borda", "degradacao_fogo",
      "degradacao_disturbio_dossel", "degradacao_corte_seletivo",
      "solo_estoque_carbono", "solo_granulometria", "solo_textura",
      "solo_pedregosidade",
      "carbono_biomassa_acima_solo",
      "atmosfera_temperatura", "atmosfera_precipitacao",
      "atmosfera_qualidade_ar",
      "risco_deslizamentos", "risco_inundacoes", "risco_seguranca_hidrica"
    ),
    tema = c(
      rep("cobertura_e_uso", 14), rep("fogo", 5), rep("agua", 5),
      rep("degradacao", 5), rep("solo", 4), rep("carbono", 1),
      rep("atmosfera", 3), rep("risco_climatico", 3)
    ),
    variavel = c(
      "cobertura_30m", "desmatamento", "vegetacao_secundaria",
      "idade_vegetacao_secundaria", "mineracao", "irrigacao",
      "agricultura_segunda_safra", "frequencia_cultivos_anual",
      "frequencia_cultivos_media",
      "cobertura_10m", "pastagem_idade", "pastagem_vigor", "areas_urbanizadas",
      "infraestrutura",
      "area_queimada_cobertura", "area_queimada_mensal", "fogo_severidade",
      "fogo_tamanho_cicatriz", "fogo_tempo_desde",
      "superficie_agua", "agua_corpos_hidricos", "agua_frequencia",
      "agua_tempo_permanencia", "agua_tempo_desde_ultima",
      "degradacao_fragmentacao", "degradacao_borda", "degradacao_fogo",
      "degradacao_disturbio_dossel", "degradacao_corte_seletivo",
      "solo_estoque_carbono", "solo_granulometria", "solo_textura",
      "solo_pedregosidade",
      "carbono_biomassa_acima_solo",
      "atmosfera_temperatura", "atmosfera_precipitacao",
      "atmosfera_qualidade_ar",
      "risco_deslizamentos", "risco_inundacoes", "risco_seguranca_hidrica"
    ),
    titulo = c(
      "Cobertura e uso da terra 30 m (Cole\u00e7\u00e3o 11)",
      "Desmatamento - perda de vegeta\u00e7\u00e3o nativa anual",
      "Vegeta\u00e7\u00e3o secund\u00e1ria anual",
      "Idade da vegeta\u00e7\u00e3o secund\u00e1ria",
      "Subst\u00e2ncia minerada (minera\u00e7\u00e3o)",
      "Sistemas de irriga\u00e7\u00e3o",
      "Uso agr\u00edcola - 2\u00aa safra",
      "Frequ\u00eancia anual de cultivos (10 m)",
      "Frequ\u00eancia m\u00e9dia de cultivos (10 m)",
      "Cobertura e uso da terra 10 m (Cole\u00e7\u00e3o 4)",
      "Idade da pastagem",
      "Condi\u00e7\u00e3o de vigor da pastagem",
      "\u00c1reas urbanizadas",
      "Infraestrutura",
      "\u00c1rea queimada anual por classe de cobertura",
      "\u00c1rea queimada mensal",
      "Severidade do fogo",
      "Tamanho da cicatriz de fogo",
      "Tempo desde a \u00faltima ocorr\u00eancia de fogo",
      "Superf\u00edcie de \u00e1gua anual (Cole\u00e7\u00e3o 5)",
      "Corpos h\u00eddricos",
      "Frequ\u00eancia da superf\u00edcie de \u00e1gua",
      "Tempo de perman\u00eancia da \u00e1gua",
      "Tempo desde a \u00faltima superf\u00edcie de \u00e1gua",
      "Fragmenta\u00e7\u00e3o da paisagem",
      "Efeito de borda",
      "Degrada\u00e7\u00e3o por fogo",
      "Frequ\u00eancia de dist\u00farbio de dossel",
      "Corte seletivo",
      "Estoque de carbono org\u00e2nico do solo",
      "Granulometria (argila, silte, areia)",
      "Textura do solo (grupo, subgrupo, classe)",
      "Pedregosidade (profundidade at\u00e9 o limite)",
      "Carbono da biomassa acima do solo",
      "Temperatura do ar (m\u00e9dia, m\u00e1xima, m\u00ednima, ondas de calor)",
      "Precipita\u00e7\u00e3o (anual, mensal, anomalia, dias sem chuva)",
      "Qualidade do ar (MP10 e MP2,5)",
      "\u00c1reas urbanas suscet\u00edveis a deslizamentos",
      "\u00c1reas urbanas suscet\u00edveis a inunda\u00e7\u00f5es, enxurradas e alagamentos",
      "\u00cdndice de Seguran\u00e7a H\u00eddrica"
    ),
    colecao = c(
      "11", "11", "11", "11", "11", "11", "11", "11", "11",
      "4", "11", "11", "5", "1 (beta)",
      "5.1", "5.1", "5.1", "5.1", "5.1",
      "5", "5", "5", "5", "5",
      "beta", "beta", "beta", "beta", "beta",
      "4 (beta)", "4 (beta)", "4 (beta)", "4 (beta)",
      "1 (beta)",
      "2", "2", "2",
      "1 (beta)", "1 (beta)", "1 (beta)"
    ),
    tipo = c(
      "drive",
      "xlsx_wp", "xlsx_wp", "drive", "xlsx_wp", "xlsx_wp", "xlsx_wp",
      "xlsx_wp", "xlsx_wp",
      "gee", "gee", "gee", "gee", "gee",
      "zip_wp", "zip_wp", "zip_wp", "zip_wp", "zip_wp",
      "zip_wp", "gee", "gee", "gee", "gee",
      "gee", "gee", "gee", "gee", "gee",
      "gee", "gee", "gee", "gee",
      "gee",
      "gee", "gee", "gee",
      "gee", "gee", "gee"
    ),
    url = c(
      "https://drive.google.com/uc?id=1otOqymHuixvkRGVl65zTTNyfaHo46Gqk&export=download",
      u("2026/10/MAPBIOMAS-BRAZIL-DEFORESTATION-ANNUAL-MUNICIPALITY-COLLECTION_11.xlsx"),
      u("2026/10/MAPBIOMAS-BRAZIL-SECONDARY-VEGETATION-MUNICIPALITY-COLLECTION_11.xlsx"),
      "https://drive.google.com/uc?id=1at35OL5mvqyDeTCBCC8yHC0uJrIdGvZX&export=download",
      u("2026/10/MAPBIOMAS-BRAZIL-MINED-SUBSTANCES-MUNICIPALITY-COLLECTION_11.xlsx"),
      u("2026/09/MAPBIOMAS-BRAZIL-IRRIGATION-SYSTEMS-MUNICIPALITY-COLLECTION_11.xlsx"),
      u("2026/09/MAPBIOMAS-BRAZIL-AGRICULTURE-USE-SECOND-CROP-MUNICIPALITY.xlsx"),
      u("2026/09/MAPBIOMAS-BRAZIL-ANNUAL-NUMBER-OF-CROP-CYCLES-MUNICIPALITY_10M.xlsx"),
      u("2026/09/MAPBIOMAS-BRAZIL-AVERAGE-NUMBER-OF-CROP-CYCLES-MUNICIPALITY_10M.xlsx"),
      NA, NA, NA, NA, NA,
      u("2026/12/MAPBIOMAS-BRAZIL-FIRE-ANNUAL_BURNED_AREA_BY_COVERAGE-COLLECTION_11-MULTIPLE_TERRITORIES.zip"),
      u("2026/12/MAPBIOMAS-BRAZIL-FIRE-MONTHLY_BURNED_AREAS-COLLECTION_5.1-MULTIPLE_TERRITORIES.zip"),
      u("2026/12/MAPBIOMAS-BRAZIL-FIRE-ANNUAL_FIRE_SEVERITY-COLLECTION_5.1-MULTIPLE_TERRITORIES.zip"),
      u("2026/12/MAPBIOMAS-BRAZIL-FIRE-ANNUAL_FIRE_SCAR_SIZE-COLLECTION_5.1-MULTIPLE_TERRITORIES.zip"),
      u("2026/12/MAPBIOMAS-BRAZIL-FIRE-INTERVAL_SINCE_LAST_FIRE-COLLECTION_5.1-MULTIPLE_TERRITORIES.zip"),
      u("2026/10/5-MAPBIOMAS-BRAZIL-WATER-ANNUAL-SURFACE-WATER-COLLECTION_5-MULTIPLE_TERRITORIES.zip"),
      NA, NA, NA, NA,
      NA, NA, NA, NA, NA,
      NA, NA, NA, NA,
      NA,
      NA, NA, NA,
      NA, NA, NA
    ),
    url_alt = c(
      "https://data.mapbiomas.org/api/access/datafile/254?format=original",
      "https://data.mapbiomas.org/api/access/datafile/485?format=original",
      "https://data.mapbiomas.org/api/access/datafile/310?format=original",
      NA,
      "https://data.mapbiomas.org/api/access/datafile/336?format=original",
      NA, NA, NA, NA,
      rep(NA_character_, 31)
    ),
    padrao_arquivo = c(
      NA, NA, NA, NA, NA, NA, NA, NA, NA,
      NA, NA, NA, NA, NA,
      "(^|-)MUNICIPALITIES\\.xlsm$", "(^|-)MUNICIPALITIES\\.xlsm$", "(^|-)MUNICIPALITIES\\.xlsm$",
      "(^|-)MUNICIPALITIES\\.xlsm$", "(^|-)MUNICIPALITIES\\.xlsm$",
      "(^|-)MUNICIPALITIES\\.xlsm$",
      rep(NA_character_, 20)
    ),
    layout = c(
      "cobertura", "transicao", "transicao", "transicao", "mineracao",
      "irrigacao", "generico", "generico", "generico",
      rep("raster", 5),
      rep("territorio", 6),
      rep("raster", 8),
      rep("raster", 4),
      "raster",
      rep("raster", 3),
      rep("raster", 3),
      rep("raster", 1)
    ),
    ano_inicio = c(
      1985L, 1987L, 1987L, 1987L, 1985L, 1985L, 2000L, 2017L, 2017L,
      NA, NA, NA, NA, NA,
      1985L, 1985L, 1985L, 1985L, 1985L,
      1985L, NA, NA, NA, NA,
      NA, NA, NA, NA, NA,
      1985L, NA, NA, NA,
      2013L,
      NA, NA, 2003L,
      NA, NA, NA
    ),
    ano_fim = c(
      2025L, 2025L, 2025L, 2025L, 2025L, 2025L, 2025L, 2025L, 2025L,
      NA, NA, NA, NA, NA,
      2024L, 2025L, 2025L, 2025L, 2025L,
      2025L, NA, NA, NA, NA,
      NA, NA, NA, NA, NA,
      2025L, NA, NA, NA,
      2025L,
      NA, NA, 2025L,
      NA, NA, NA
    ),
    status = c(
      rep("estavel", 9),
      "raster_externo", "raster_externo", "raster_externo", "raster_externo",
      "beta",
      rep("estavel", 5),
      "estavel",
      rep("raster_externo", 4),
      rep("beta", 5),
      rep("raster_externo", 4),
      "beta",
      rep("raster_externo", 3),
      rep("beta", 3)
    ),
    rota = c(
      "Estat\u00edstica municipal oficial (xlsx 78 MB via Google Drive) - tabular",
      rep("Estat\u00edstica municipal oficial (xlsx) - tabular", 7),
      "Estat\u00edstica municipal oficial (xlsx) - tabular",
      g("cole\u00e7\u00e3o 4 (Sentinel-2, 10 m); sem tabela municipal. GeoTIFF em https://brasil.mapbiomas.org/downloads/mapas-para-download-geotiff/"),
      g("Cole\u00e7\u00e3o 11, produtos de pastagem (idade e vigor); raster 30 m"),
      g("Cole\u00e7\u00e3o 11, produto de pastagem (idade e vigor); raster 30 m"),
      "Raster MapBiomas \u00c1reas Urbanizadas (GeoTIFF/GEE); sem tabela municipal (a classe 24 \u00e1rea urbanizada existe na cobertura_30m)",
      "MapBiomas Infraestrutura (BETA): raster/GEE; sem tabela municipal",
      rep("Estat\u00edstica municipal oficial (xlsm dentro de zip) - tabular", 5),
      "Estat\u00edstica municipal oficial (xlsm dentro de zip) - tabular",
      rep(g("Cole\u00e7\u00e3o 5 do MapBiomas \u00c1gua; derive as m\u00e9tricas em GEE (reduceRegions) ou use os mapas GeoTIFF"), 4),
      rep("MapBiomas Degrada\u00e7\u00e3o (BETA): raster/GEE; sem tabela municipal", 5),
      paste0(g(BASE_GEE_SCRIPTS_SOLO, ":carbon_organic_carbon_t_ha"),
             "; reposit\u00f3rio SoilData do MapBiomas Solo (https://data.inpe.br/geodinamica/soil/soil/)"),
      g(paste0(BASE_GEE_SCRIPTS_SOLO, ":granulometry_clay, granulometry_silt, granulometry_sand (camadas de 0 a 100 cm, 10 cm)")),
      g(paste0(BASE_GEE_SCRIPTS_SOLO, ":textural_groups, textural_subgroups, textural_classes")),
      g(paste0(BASE_GEE_SCRIPTS_SOLO, ":soil_depth_stoniness_50_v1 e soil_depth_stoniness_90_v1")),
      "MapBiomas Carbono Cole\u00e7\u00e3o 1 (beta): GEE/GeoTIFF; reposit\u00f3rio CarbonData (https://stg.mapbiomas.org/)",
      "MapBiomas Atmosfera Cole\u00e7\u00e3o 2: assets GEE; para s\u00e9rie di\u00e1ria municipal use o pacote climateR (Mosqlimate/Open-Meteo)",
      "MapBiomas Atmosfera Cole\u00e7\u00e3o 2: assets GEE; para s\u00e9rie di\u00e1ria municipal use o pacote climateR",
      "MapBiomas Atmosfera Cole\u00e7\u00e3o 2: assets GEE (MP10, MP2,5 anuais e mensais); para s\u00e9rie di\u00e1ria municipal use o pacote sisamR",
      rep("MapBiomas Risco Clim\u00e1tico Cole\u00e7\u00e3o 1 (beta): assets GEE", 3)
    ),
    aliases = c(
      "cobertura uso terra lulc land use cover cobertura_vegetal remanescente floresta",
      "desmatamento perda vegetacao nativa deforestation",
      "vegetacao secundaria secundaria regeneracao",
      "idade vegetacao secundaria",
      "mineracao garimpo mining",
      "irrigacao irrigated",
      "agricultura segunda safra safrinha soja milho",
      "frequencia cultivos ciclo 10m",
      "frequencia media cultivos 10m",
      "cobertura 10m sentinel",
      "pastagem idade",
      "pastagem vigor degradacao pasto",
      "urbano urbanizacao cidade",
      "infraestrutura rodovia hidreletrica",
      "fogo queimada area queimada fire",
      "fogo queimada mensal",
      "fogo severidade",
      "fogo cicatriz tamanho",
      "fogo tempo desde ultimo",
      "agua superficie hidrica",
      "agua corpos hidricos rio lago",
      "agua frequencia",
      "agua permanencia",
      "agua tempo desde",
      "degradacao fragmentacao",
      "degradacao borda",
      "degradacao fogo",
      "degradacao dossel disturbio",
      "degradacao corte seletivo",
      "solo carbono organico soc",
      "solo granulometria argila silte areia",
      "solo textura",
      "solo pedregosidade",
      "carbono biomassa acima do solo agb",
      "temperatura calor",
      "precipitacao chuva",
      "qualidade ar poluicao material particulado mp25 pm25",
      "risco deslizamento",
      "risco inundacao enxurrada alagamento",
      "seguranca hidrica"
    ),
    stringsAsFactors = FALSE
  )
  # Conferência de comprimento (evita erros obscuros do data.frame)
  n <- vapply(f, length, integer(1))
  if (any(n != nrow(f))) {
    erro("solosR_interno", paste0("Cat\u00e1logo desalinhado: ",
         paste(names(n)[n != nrow(f)], n[n != nrow(f)], collapse = ", "), "."))
  }
  tibble::as_tibble(f)
}

# Temas (eixos) do MapBiomas.
catalogo_temas <- function() {
  tibble::tibble(
    tema = c("cobertura_e_uso", "fogo", "agua", "degradacao", "solo",
             "carbono", "atmosfera", "risco_climatico"),
    titulo = c("Cobertura e uso da terra", "Fogo", "\u00c1gua",
               "Degrada\u00e7\u00e3o", "Solo", "Carbono", "Atmosfera",
               "Risco clim\u00e1tico"),
    descricao = c(
      "Mapas anuais de cobertura e uso da terra (30 m e 10 m), agricultura, pastagem, minera\u00e7\u00e3o, \u00e1reas urbanizadas, perda de vegeta\u00e7\u00e3o nativa, vegeta\u00e7\u00e3o secund\u00e1ria e infraestrutura.",
      "Ocorr\u00eancia de fogo, \u00e1rea queimada, severidade, tamanho de cicatriz e tempo desde a \u00faltima ocorr\u00eancia.",
      "Corpos h\u00eddricos, superf\u00edcie de \u00e1gua, frequ\u00eancia anual, tempo de perman\u00eancia e tempo desde a \u00faltima ocorr\u00eancia.",
      "Fragmenta\u00e7\u00e3o, borda, fogo, vegeta\u00e7\u00e3o secund\u00e1ria, dist\u00farbio de dossel e corte seletivo (BETA).",
      "Estoque de carbono org\u00e2nico do solo, granulometria, textura e pedregosidade (MapBiomas Solo / SoilData).",
      "Carbono da biomassa acima do solo (MapBiomas Carbono / CarbonData).",
      "Temperatura, precipita\u00e7\u00e3o e qualidade do ar.",
      "\u00c1reas urbanas suscet\u00edveis a deslizamentos e a inunda\u00e7\u00f5es/enxurradas/alagamentos, e \u00edndice de seguran\u00e7a h\u00eddrica (BETA)."
    )
  )
}

# Normaliza um pedido de variável/tema (aceita id ou alias).
# Devolve as linhas do catálogo correspondentes.
resolver_variavel <- function(variavel = NULL, tema = NULL, fonte = NULL) {
  cat <- catalogo_fontes()
  if (!is.null(tema)) {
    tk <- chave_texto(tema)
    t <- catalogo_temas()
    ok <- chave_texto(t$tema) %in% tk | chave_texto(t$titulo) %in% tk
    if (!any(ok)) {
      erro("solosR_tema_invalido", paste0(
        "Tema desconhecido: \"", paste(tema, collapse = ", "), "\". ",
        "Use listar_temas_solos()."))
    }
    cat <- cat[cat$tema %in% t$tema[ok], , drop = FALSE]
  }
  if (!is.null(fonte)) {
    # Termos aceitos: o texto inteiro e cada palavra (sem acento, sem espaço)
    termos <- unique(unlist(lapply(as.character(fonte), function(v) {
      w <- strsplit(trimws(v), "\\s+")[[1]]
      chave_texto(c(w, v))
    })))
    termos <- termos[!is.na(termos)]
    palavras_aliases <- lapply(strsplit(as.character(cat$aliases), " "), chave_texto)
    ok <- chave_texto(cat$id) %in% termos | chave_texto(cat$variavel) %in% termos |
      vapply(palavras_aliases, function(a) any(termos %in% a), logical(1))
    if (!any(ok)) {
      erro("solosR_variavel_invalida", paste0(
        "Vari\u00e1vel desconhecida: \"", paste(fonte, collapse = ", "), "\". ",
        "Use listar_variaveis_solos() para ver as op\u00e7\u00f5es."))
    }
    cat <- cat[ok, , drop = FALSE]
  }
  if (nrow(cat) == 0) {
    erro("solosR_variavel_invalida", "Nenhuma vari\u00e1vel corresponde ao filtro.")
  }
  cat
}

# Legenda da cobertura 30 m (Cole\u00e7\u00e3o 11), com nome em portugu\u00eas.
# Gerada em data-raw/gerar_legenda.R a partir do arquivo oficial.
legenda_cobertura <- function() {
  if (!is.null(LEGENDA$dados)) return(LEGENDA$dados)
  ns <- asNamespace("solosR")
  leg <- NULL
  if (exists("legenda_cobertura_col11", envir = ns, inherits = FALSE)) {
    leg <- get("legenda_cobertura_col11", envir = ns, inherits = FALSE)
  } else {
    # sob pkgload::load_all() os dados de data/ n\u00e3o entram no namespace;
    # l\u00ea o arquivo direto do pacote.
    caminhos <- c(system.file("data", "legenda_cobertura_col11.rda", package = "solosR"),
                  file.path(getNamespaceInfo("solosR", "path"), "data",
                            "legenda_cobertura_col11.rda"))
    arq <- caminhos[file.exists(caminhos)]
    arq <- if (length(arq)) arq[1] else ""
    if (nzchar(arq)) {
      e <- new.env()
      load(arq, envir = e)
      leg <- e$legenda_cobertura_col11
    }
  }
  if (is.null(leg)) {
    erro("solosR_interno", "Base de legenda n\u00e3o encontrada. Reinstale o solosR.")
  }
  LEGENDA$dados <- leg
  leg
}
