test_that("listar_temas_solos cobre os 8 eixos do MapBiomas", {
  t <- listar_temas_solos()
  expect_equal(nrow(t), 8)
  expect_setequal(t$tema, c("cobertura_e_uso", "fogo", "agua", "degradacao",
                            "solo", "carbono", "atmosfera", "risco_climatico"))
  # só cobertura_e_uso, fogo e água têm tabela municipal oficial
  expect_setequal(t$tema[t$tem_tabela_municipal], c("cobertura_e_uso", "fogo", "agua"))
})

test_that("listar_variaveis_solos devolve status coerente com a fonte", {
  v <- listar_variaveis_solos()
  expect_true(all(v$status %in% c("estavel", "raster_externo", "beta")))
  # estáveis têm URL e layout tabular
  est <- v[v$status == "estavel", ]
  expect_true(all(!is.na(est$url)))
  expect_true(all(est$layout %in% c("cobertura", "transicao", "mineracao", "irrigacao", "generico", "territorio")))
  # raster não tem URL de download nem aba
  ras <- v[v$status != "estavel", ]
  expect_true(all(is.na(ras$url)))
  expect_true(all(!is.na(ras$rota)))
  expect_equal(nrow(listar_variaveis_solos(tabular_se_nao = "remove")), nrow(est))
})

test_that("listar_variaveis_solos filtra por tema e status", {
  expect_true(all(listar_variaveis_solos(tema = "fogo")$tema == "fogo"))
  expect_equal(nrow(listar_variaveis_solos(tema = "\u00c1gua")), 5)
  expect_true(all(listar_variaveis_solos(status = "beta")$status == "beta"))
  expect_equal(nrow(listar_variaveis_solos(tema = "solo")), 4)
})

test_that("resolver_variavel aceita id e alias", {
  expect_equal(solosR:::resolver_variavel(fonte = "desmatamento")$id, "desmatamento")
  expect_true("cobertura_30m" %in% solosR:::resolver_variavel(fonte = "floresta")$id)
  expect_true("solo_estoque_carbono" %in% solosR:::resolver_variavel(fonte = "soc")$id)
  expect_error(solosR:::resolver_variavel(fonte = "xyz"), class = "solosR_variavel_invalida")
  expect_error(solosR:::resolver_variavel(tema = "xyz"), class = "solosR_tema_invalido")
})

test_that("variáveis sem tabela municipal geram erro orientativo", {
  expect_error(baixar_solos(fonte = "solo_estoque_carbono", nao_tabular = "erro"),
               class = "solosR_nao_tabular")
  expect_message(baixar_solos(tema = "solo"), "SoilData|GEE")
})

test_that("legenda da cobertura 30 m tem classes, níveis e explicação", {
  l <- listar_classes_solos(nivel = 1)
  expect_true(all(c("classe_id", "class_level_1", "nome_pt", "uso_na_saude") %in% names(l)))
  expect_true("Pastagem" %in% l$nome_pt)
  lav <- listar_classes_solos(classe_pt = "Lavoura|Soja")
  expect_true("Soja" %in% lav$nome_pt)
  expect_false(any(is.na(lav$uso_na_saude)))
})
