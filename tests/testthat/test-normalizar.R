test_that("normalizar_uf aceita sigla, nome e código", {
  expect_equal(solosR:::normalizar_uf(c("rj", "Rio de Janeiro", 33, "SP", "são paulo")),
               c("RJ", "RJ", "RJ", "SP", "SP"))
  expect_error(solosR:::normalizar_uf("ZZ"), class = "solosR_uf_invalida")
  expect_true(is.na(solosR:::normalizar_uf("ZZ", silencioso = TRUE)))
})

test_that("uf_por_codigo deriva a UF do código de 7 dígitos", {
  expect_equal(solosR:::uf_por_codigo(c("3304557", "1100205", "5104542")),
               c("RJ", "RO", "MT"))
})

test_that("padronizar_cod_municipio mantém 7 dígitos e checa a UF", {
  # números viram texto com 7 dígitos; 8 dígitos com zero final são aceitos
  expect_equal(solosR:::padronizar_cod_municipio(c(3304557, 1100205, 11002050)),
               c("3304557", "1100205", "1100205"))
  # código que começa com 0 (ex.: 0100...) não perde o zero
  expect_equal(solosR:::padronizar_cod_municipio("1100205"), "1100205")
  # UF divergente gera erro
  expect_error(solosR:::padronizar_cod_municipio("3304557", uf_esperada = "SP"),
               class = "solosR_uf_divergente")
  expect_equal(solosR:::padronizar_cod_municipio("3304557", uf_esperada = "RJ"), "3304557")
  # inválidos viram NA com aviso
  expect_warning(solosR:::padronizar_cod_municipio(c("3304557", "123")),
                 class = "solosR_cod_invalido")
  expect_equal(suppressWarnings(solosR:::padronizar_cod_municipio(c("3304557", "123"))),
               c("3304557", NA))
})

test_that("padronizar_ano aceita 1985, 'y1985' e 'x2020'", {
  expect_equal(solosR:::padronizar_ano(c("y1985", "x2020", "2019", 2021)),
               c(1985L, 2020L, 2019L, 2021L))
})

test_that("colunas_ano reconhece colunas de ano e ignora as demais", {
  expect_equal(solosR:::colunas_ano(c("y1985", "x2020", "2019", "classe_id", "1985_1986")),
               c(TRUE, TRUE, TRUE, FALSE, FALSE))
})

test_that("separar_codigo_classe separa número e rótulo", {
  r <- solosR:::separar_codigo_classe(c("1.1. Forest Formation", "3.2.1.2. Sugar cane", "Pastagem"))
  expect_equal(r$codigo, c("1.1", "3.2.1.2", NA))
  expect_equal(r$rotulo, c("Forest Formation", "Sugar cane", "Pastagem"))
})
