# Helpers dos testes ------------------------------------------------------

# Arquivo de exemplo instalado em inst/extdata.
arq_ext <- function(nome) {
  system.file("extdata", nome, package = "solosR", mustWork = TRUE)
}

# Lê um CSV mock com cabeçalho igual ao arquivo oficial do MapBiomas.
# (ler_planilha() faz o mesmo com xlsx; aqui evita depender do readxl nos testes)
ler_fixture <- function(nome) {
  p <- testthat::test_path("fixtures", nome)
  df <- utils::read.csv(p, colClasses = "character", check.names = FALSE,
                        row.names = NULL,
                        stringsAsFactors = FALSE, fileEncoding = "UTF-8")
  names(df) <- solosR:::limpar_nomes(names(df))
  df
}

# Linha do catálogo (fonte) para um id.
fonte <- function(id) {
  f <- solosR:::catalogo_fontes()
  f[f$id == id, , drop = FALSE]
}

# Malha "mock" (sem geobr): áreas reais do geobr (EPSG:5880) para os 92
# municípios do RJ (fixtures/malha_mock_rj_rn.csv) e dois do RN. Assim os
# percentuais dos testes ficam realistas (ex.: Paraty ~90% de floresta).
malha_mock <- function(uf, ano_malha = NULL, geometria = FALSE) {
  tab <- utils::read.csv(testthat::test_path("fixtures", "malha_mock_rj_rn.csv"),
                         colClasses = c(cod_municipio = "character"),
                         stringsAsFactors = FALSE)
  tab[tab$uf == uf, , drop = FALSE]
}

# Área (ha, EPSG:5880) do município na malha mock (ex.: Rio de Janeiro).
area_mock <- function(cod) {
  tab <- malha_mock(solosR:::uf_por_codigo(cod)[1])
  tab$area_total_ha[match(cod, tab$cod_municipio)]
}

# Ativa a malha mock durante a execução de `codigo`.
com_malha_mock <- function(codigo) {
  withr::with_options(list(solosR.funcao_area = malha_mock), codigo)
}
