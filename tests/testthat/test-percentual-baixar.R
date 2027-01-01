# area_total_ha / pct_area_municipio direto do baixar_solos() --------------

test_that("baixar_solos() devolve area_ha, area_total_ha e pct_area_municipio", {
  arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
  d <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                   arquivos = arq, verbose = FALSE))
  expect_true(all(c("area_ha", "area_total_ha", "pct_area_municipio") %in% names(d)))
  expect_equal(d$area_ha, d$valor_ha)
  expect_true(all(is.na(d$area_total_ha) | d$area_total_ha > 0))
  esperado <- 100 * d$valor_ha / d$area_total_ha
  expect_equal(d$pct_area_municipio, esperado)
  # áreas reais: o total do MapBiomas por município nunca passa da malha (com folga)
  expect_true(all(d$pct_area_municipio <= 100, na.rm = TRUE))
  # último do recorte: as duas colunas calculadas
  expect_equal(tail(names(d), 2), c("area_total_ha", "pct_area_municipio"))
})

test_that("percentual = FALSE volta só valor_ha", {
  arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
  d <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                    arquivos = arq, percentual = FALSE, verbose = FALSE)
  expect_false("pct_area_municipio" %in% names(d))
  expect_true("valor_ha" %in% names(d))
})

test_that("percentual não depende de geometria (só da malha mock)", {
  arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
  d <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                   municipio = "Rio de Janeiro", arquivos = arq,
                                   verbose = FALSE))
  rj <- d[d$classe_pt == "Área Urbanizada", , drop = FALSE]
  expect_true(nrow(rj) > 0)
  expect_equal(unique(rj$area_total_ha), area_mock("3304557"), tolerance = 1e-6)
  expect_equal(rj$pct_area_municipio, 100 * rj$valor_ha / area_mock("3304557"),
               tolerance = 1e-6)
})

test_that("calcular_percentual_municipal aceita tabela sem class_level_*", {
  # regressão: área queimada por classe (Fogo 5.1) usa só `classe`
  d <- data.frame(cod_municipio = c("3304557", "3304557", "3304557", "3304557"),
                  municipio = "Rio de Janeiro", uf = "RJ", ano = 2023L,
                  valor_ha = c(10, 20, 5, 30),
                  classe = c("Formação Florestal", "Pastagem",
                             "Formação Florestal", "Área Urbanizada"),
                  stringsAsFactors = FALSE)
  p <- com_malha_mock(calcular_percentual_municipal(d, nivel = 4, verbose = FALSE))
  expect_equal(nrow(p), 3)
  agg <- stats::aggregate(p$area_ha, list(p$classe), sum)
  expect_equal(agg$x[agg$Group.1 == "Formação Florestal"], 15)
  expect_true(all(p$pct_area_municipio <= 100))
})

test_that("recorte municipal também vale no calcular_percentual_municipal/grupo", {
  arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
  rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                     arquivos = arq, percentual = FALSE, verbose = FALSE)
  p <- com_malha_mock(calcular_percentual_municipal(rj, ano = 2020, nivel = 1,
                                                    municipio = c("Paraty", "Niterói"),
                                                    verbose = FALSE))
  expect_setequal(unique(p$municipio), c("Paraty", "Niterói"))
  g <- com_malha_mock(calcular_percentual_grupo(
    rj, ano = 2020, municipio = "Paraty",
    grupos = list("Remanescente florestal" = "Forest"), verbose = FALSE))
  expect_equal(unique(g$municipio), "Paraty")
  expect_true(g$pct_area_municipio[1] > 80)
})

test_that("prefiltrar_bruto mantém a UF pedida", {
  df <- data.frame(cod_municipio = c("3304557", "3550308", "1400100"),
                   municipio = c("Rio de Janeiro", "São Paulo", "Boa Vista"),
                   y2020 = 1:3)
  expect_equal(solosR:::prefiltrar_bruto(df, NULL, "RJ")$cod_municipio, "3304557")
  expect_equal(solosR:::prefiltrar_bruto(df, NULL, c("RJ", "RR"))$cod_municipio,
               c("3304557", "1400100"))
  r <- solosR:::resolver_recorte(municipio = "sao paulo")
  expect_equal(solosR:::prefiltrar_bruto(df, r)$cod_municipio, "3550308")
})
