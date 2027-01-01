# Recorte por municípios e verbose ----------------------------------------

rj_arq <- function() system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")

test_that("chave_municipio ignora acento, caixa e sufixo ' - UF'", {
  k <- solosR:::chave_municipio(c("Angra dos Reis", "ANGRA DOS REIS",
                                  "Angra dos Reis - RJ", "São Paulo", "sao paulo"))
  expect_equal(k[1:3], rep("angradosreis", 3))
  expect_equal(k[4], k[5])
})

test_that("resolver_recorte aceita códigos, nomes e mistura", {
  r <- solosR:::resolver_recorte(c("3304557"), c("Paraty", "3303302"), uf = "RJ")
  expect_setequal(r$cods, c("3304557", "3303302"))
  expect_equal(r$nomes, "paraty")
  expect_false(solosR:::recorte_vazio(r))
  expect_true(solosR:::recorte_vazio(solosR:::resolver_recorte()))
  expect_error(solosR:::resolver_recorte(municipio = ""), class = "solosR_arg")
})

test_that("recorte por nome e por código na tabela padronizada", {
  rj <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                    arquivos = rj_arq(), verbose = FALSE))
  cod <- unique(rj$cod_municipio[rj$municipio == "Paraty"])
  d <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", ano = 2020,
                                   municipio = c("PARATY", "Angra dos Reis", cod),
                                   arquivos = rj_arq(), verbose = FALSE))
  expect_setequal(unique(d$municipio), c("Paraty", "Angra dos Reis"))
  expect_true(all(d$ano == 2020))
})

test_that("nome inexistente e ambíguo geram aviso com classe própria", {
  arq <- rj_arq()
  expect_warning(
    com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                municipio = c("Paraty", "Xyzabc"), arquivos = arq,
                                verbose = FALSE)),
    class = "solosR_municipio_ausente")
  expect_warning(
    com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                municipio = "Rio", arquivos = arq, verbose = FALSE)),
    class = "solosR_municipio_ambiguo")
})

test_that("nome parcial e inequívoco é resolvido", {
  d <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                   municipio = "Cachoeiras", arquivos = rj_arq(),
                                   verbose = FALSE))
  expect_equal(unique(d$municipio), "Cachoeiras de Macacu")
})

test_that("verbose mostra as etapas e verbose = FALSE é silencioso", {
  arq <- rj_arq()
  expect_message(
    com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                arquivos = arq, verbose = TRUE)),
    "Etapa 4/5")
  expect_silent(
    com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                arquivos = arq, verbose = FALSE)))
  rj <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                    arquivos = arq, verbose = FALSE))
  expect_message(com_malha_mock(calcular_percentual_municipal(rj, ano = 2020, nivel = 1)),
                 "Etapa 4/4")
  expect_silent(com_malha_mock(calcular_percentual_municipal(rj, ano = 2020, nivel = 1,
                                                             verbose = FALSE)))
})

test_that("cache de recorte não mistura UF", {
  expect_false(identical(solosR:::chave_recorte(ufs = "RJ"), solosR:::chave_recorte(ufs = "SP")))
  expect_equal(solosR:::chave_recorte(ufs = "RJ"), solosR:::chave_recorte(ufs = "RJ"))
  cd <- tempfile("cache")
  f <- fonte("cobertura_30m")
  p1 <- solosR:::caminho_padronizado(cd, f, NULL, "RJ")
  p2 <- solosR:::caminho_padronizado(cd, f, NULL, "SP")
  p0 <- solosR:::caminho_padronizado(cd, f)
  expect_false(p1 == p2)
  expect_true(grepl("recortes", p1))
  expect_true(grepl("padronizado.rds$", p0))
})
