# Mocks de schema: cada layout real do MapBiomas (verificado em 01/01/2027)

test_that("layout cobertura (Coleção 11) vira formato longo canônico", {
  d <- solosR:::padronizar_tabela(ler_fixture("cobertura_col11_min.csv"), fonte("cobertura_30m"))
  cols <- c("fonte_id", "tema", "variavel", "cod_municipio", "municipio", "uf",
            "ano", "valor_ha", "classe_id", "classe_pt",
            "class_level_0", "class_level_1", "class_level_2", "class_level_3", "class_level_4")
  expect_true(all(cols %in% names(d)))
  expect_equal(nrow(d), 10)                        # 5 classes x 2 anos
  expect_equal(sort(unique(d$ano)), c(2019L, 2020L))
  expect_equal(unique(d$cod_municipio), "3304557")
  expect_equal(unique(d$uf), "RJ")
  expect_equal(unique(d$nome_uf), "Rio de Janeiro")
  # prefixos numéricos das classes são removidos e guardados em cod_*
  expect_equal(unique(d$class_level_1[grepl("Forest", d$class_level_1)]), "Forest")
  expect_equal(unique(d$cod_class_level_1[grepl("Forest", d$class_level_1)]), "1")
  expect_equal(unique(d$cod_class_level_3[d$classe_id == "39" & d$ano == 2020]), "3.2.1")
  # nome em português vindo da legenda oficial
  expect_equal(unique(d$classe_pt[d$classe_id == "15"]), "Pastagem")
  expect_equal(unique(d$classe_pt[d$classe_id == "39"]), "Soja")
  expect_equal(d$valor_ha[d$classe_id == "39" & d$ano == 2020], 12.5)
})

test_that("layout território (fogo/água) separa município e UF", {
  d <- solosR:::padronizar_tabela(ler_fixture("territorio_min.csv"), fonte("area_queimada_cobertura"))
  expect_equal(unique(d$municipio), c("Riachuelo", "Natal"))
  expect_equal(unique(d$uf), "RN")
  expect_equal(sum(d$valor_ha[d$ano == 2020 & d$cod_municipio == "2410900"]), 10.3)
})

test_that("layout mineração mantém atividade e superfície", {
  d <- solosR:::padronizar_tabela(ler_fixture("mineracao_min.csv"), fonte("mineracao"))
  expect_equal(sort(unique(d$class_level_1)), c("Garimpo", "Industrial"))
  expect_equal(unique(d$class_level_2), "Solo exposto")
  expect_equal(unique(d$classe[d$classe_id == "1111"]), "Ouro")
})

test_that("layout irrigação mantém sistema e cultura", {
  d <- solosR:::padronizar_tabela(ler_fixture("irrigacao_min.csv"), fonte("irrigacao"))
  expect_true(all(c("classe_irrigacao", "classe_agricultura") %in% names(d)))
  expect_equal(unique(d$classe_agricultura), "Soybean")
  expect_equal(nrow(d), 4)
})

test_that("layout transição (desmatamento/veg. secundária) mantém o tipo de transição", {
  d <- solosR:::padronizar_tabela(ler_fixture("transicao_min.csv"), fonte("desmatamento"))
  expect_equal(sort(unique(d$classe_transicao)), c("Perda de Veg. Prim\u00e1ria", "Perda de Veg. Secund\u00e1ria"))
  expect_equal(unique(d$class_level_1[d$classe_id == "3"]), "Forest")
})

test_that("layout genérico (2ª safra, ciclos de cultivo) padroniza classes", {
  d <- solosR:::padronizar_tabela(ler_fixture("generico_min.csv"), fonte("frequencia_cultivos_anual"))
  expect_equal(sort(unique(d$classe)), c("1 ciclo", "2 ciclos"))
  expect_equal(d$valor_ha[d$classe == "1 ciclo" & d$ano == 2020], 22238.2)
})

test_that("tabela sem coluna de ano gera erro orientativo", {
  df <- data.frame(geocode = "3304557", x = 1)
  expect_error(solosR:::padronizar_tabela(df, fonte("cobertura_30m")), class = "solosR_formato")
})

test_that("tabela sem código do município gera erro de schema", {
  df <- data.frame(qualquer = "1", y2020 = 1)
  expect_error(solosR:::padronizar_tabela(df, fonte("cobertura_30m")), class = "solosR_schema")
})
