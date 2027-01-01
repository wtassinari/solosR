# nivel em baixar_solos(): agregacao pela hierarquia de classes -----------

arq_cob <- function() system.file("extdata", "rj_cobertura_30m_col11.xlsx",
                                  package = "solosR")

test_that("nivel = 'total' devolve uma linha por municipio", {
  r <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                   arquivos = arq_cob(), nivel = "total",
                                   verbose = FALSE))
  d <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                   arquivos = arq_cob(), verbose = FALSE))
  expect_equal(nrow(r), length(unique(d$cod_municipio)))
  expect_equal(nrow(r), length(unique(r$cod_municipio)))
  expect_equal(sum(r$valor_ha), sum(d$valor_ha), tolerance = 1e-6)
  expect_true(all(r$classe == "Total"))
  expect_equal(r$pct_area_municipio, 100 * r$valor_ha / r$area_total_ha)
  expect_true(mean(r$pct_area_municipio <= 100.001, na.rm = TRUE) > 0.9)
  expect_true("n_classes" %in% names(r))
})

test_that("nivel 0-4 soma as classes mais finas e conserva o total", {
  d <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                   arquivos = arq_cob(), verbose = FALSE))
  n0 <- length(unique(paste(d$cod_municipio, d$classe_id)))
  n4 <- nrow(com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                         arquivos = arq_cob(), nivel = 4, verbose = FALSE)))
  expect_equal(n4, n0)
  anterior <- n0
  for (k in 3:0) {
    b <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                     arquivos = arq_cob(), nivel = k, verbose = FALSE))
    expect_equal(sum(b$valor_ha), sum(d$valor_ha), tolerance = 1e-6)
    expect_true(sprintf("class_level_%d", k) %in% names(b))
    expect_lte(nrow(b), anterior)
    anterior <- nrow(b)
  }
  b1 <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                                    arquivos = arq_cob(), nivel = 1, verbose = FALSE))
  esperado <- stats::aggregate(d$valor_ha, list(d$cod_municipio, d$class_level_1), sum)
  m <- match(paste(b1$cod_municipio, b1$class_level_1), paste(esperado[[1]], esperado[[2]]))
  expect_false(anyNA(m))
  expect_equal(b1$valor_ha, esperado$x[m], tolerance = 1e-6)
  expect_true(all(b1$cod_class_level_1 %in% as.character(1:5)))
})

test_that("nivel funciona com recorte e verbose", {
  expect_message(r <- com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ",
                                                 ano = 2020, municipio = c("Paraty", "Niterói"),
                                                 arquivos = arq_cob(), nivel = 1)),
                 "class_level_1")
  expect_equal(sort(unique(r$municipio)), sort(c("Paraty", "Niterói")))
})

test_that("nivel invalido gera erro", {
  expect_error(com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ",
                                           arquivos = arq_cob(), nivel = 9)),
               class = "solosR_arg")
})

test_that("nivel sem hierarquia devolve aviso e a tabela original", {
  d <- data.frame(cod_municipio = "3304557", municipio = "Rio de Janeiro", uf = "RJ",
                  ano = 2023L, valor_ha = c(10, 20), classe = c("Fogo", "Pastagem"),
                  stringsAsFactors = FALSE)
  expect_warning(r <- agregar_nivel(d, 1L), class = "solosR_nivel_vazio")
  expect_equal(nrow(r), 2)
  expect_equal(resolver_nivel("total"), 5L)
  expect_null(resolver_nivel(NULL))
})
