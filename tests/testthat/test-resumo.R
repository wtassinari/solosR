# resumir_solos(): uma linha por município ---------------------------------

test_that("resumo tem uma linha por município e soma as classes", {
  arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
  d <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                   arquivos = arq, verbose = FALSE))
  r <- com_malha_mock(resumir_solos(d, verbose = FALSE))
  expect_equal(nrow(r), length(unique(d$cod_municipio)))
  expect_equal(sum(r$area_classes_ha), sum(d$valor_ha), tolerance = 1e-6)
  s <- stats::aggregate(d$valor_ha, list(d$cod_municipio), sum)
  m <- match(r$cod_municipio, s$Group.1)
  expect_equal(r$area_classes_ha, s$x[m], tolerance = 1e-6)
  expect_equal(r$pct_area_classes, 100 * r$area_classes_ha / r$area_total_ha)
  esperado <- r$area_total_ha - r$area_classes_ha
  expect_equal(r$area_restante_ha[esperado >= 0], esperado[esperado >= 0])
  expect_true(all(is.na(r$area_restante_ha[esperado < 0])))
  expect_equal(r$n_classes, stats::aggregate(d$valor_ha > 0, list(d$cod_municipio), sum)$x[m])
  expect_true(all(r$auditoria %in% c("ok", "divergente", NA)))
})

test_that("resumo aceita recorte por nome, ano e verbose", {
  arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
  d <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", periodo = 2015:2020,
                    arquivos = arq, verbose = FALSE)
  expect_message(r <- com_malha_mock(resumir_solos(d, ano = 2020, municipio = "Paraty")),
                 "Etapa 3/3")
  expect_equal(nrow(r), 1)
  expect_equal(r$municipio, "Paraty")
  expect_true(abs(100 - r$pct_area_classes) < 3)
  expect_silent(suppressWarnings(com_malha_mock(resumir_solos(d, ano = 2019, verbose = FALSE))))
  r6 <- com_malha_mock(resumir_solos(d, periodo = 2015:2020, uf = "RJ", verbose = FALSE))
  expect_equal(nrow(r6), 92 * 6)
})

test_that("resumo marca divergência e trata NA/zero", {
  d <- data.frame(cod_municipio = c("3304557", "3304557", "2410900"),
                  municipio = c("Rio de Janeiro", "Rio de Janeiro", "Riachuelo"),
                  uf = "RJ", ano = 2023L, valor_ha = c(100000, NA, 0),
                  classe = c("a", "b", "c"), stringsAsFactors = FALSE)
  r <- com_malha_mock(resumir_solos(d, verbose = FALSE))
  expect_equal(nrow(r), 2)
  rio <- r[r$cod_municipio == "3304557", ]
  expect_equal(rio$area_classes_ha, 100000)
  expect_true(abs(rio$pct_area_classes - 100 * 100000 / area_mock("3304557")) < 1e-6)
  expect_equal(rio$n_classes, 1)
  expect_equal(rio$n_classes_total, 2)
})

test_that("resumo com soma acima da área marca pct > 100 e restante NA", {
  d <- data.frame(cod_municipio = "3304557", municipio = "Rio de Janeiro", uf = "RJ",
                  ano = 2023L, valor_ha = 3 * area_mock("3304557"),
                  classe = "Fogo", stringsAsFactors = FALSE)
  r <- NULL
  expect_warning(r <- com_malha_mock(resumir_solos(d, verbose = FALSE)),
                 class = "solosR_pct_acima")
  expect_equal(r$pct_area_classes, 300, tolerance = 1e-6)
  expect_true(is.na(r$area_restante_ha))
  expect_equal(r$auditoria, "divergente")
})
