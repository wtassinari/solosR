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

# Malha "mock" (sem geobr): áreas fixas por município.
# Rio de Janeiro (3304557): 120.000 ha; Riachuelo/RN: 31.000 ha;
# Natal/RN: 17.000 ha.
malha_mock <- function(uf, ano_malha = NULL, geometria = FALSE) {
  tab <- data.frame(
    cod_municipio = c("3304557", "2410900", "2408102"),
    municipio = c("Rio de Janeiro", "Riachuelo", "Natal"),
    uf = c("RJ", "RN", "RN"),
    ano_malha = 2020L,
    area_km2 = c(1200, 310, 170),
    area_total_ha = c(120000, 31000, 17000),
    stringsAsFactors = FALSE
  )
  tab[tab$uf == uf, , drop = FALSE]
}

# Ativa a malha mock durante a execução de `codigo`.
com_malha_mock <- function(codigo) {
  withr::with_options(list(solosR.funcao_area = malha_mock), codigo)
}
