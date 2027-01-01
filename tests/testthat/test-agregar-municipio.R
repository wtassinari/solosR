# agregar_solos_mun(): soma qualquer recorte por municipio -----------------

rj_cob <- function() {
  com_malha_mock(baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                              arquivos = system.file("extdata",
                                                     "rj_cobertura_30m_col11.xlsx",
                                                     package = "solosR"),
                              verbose = FALSE))
}

test_that("soma conserva o total e devolve uma linha por municipio", {
  rj <- rj_cob()
  m <- com_malha_mock(agregar_solos_mun(rj, verbose = FALSE))
  expect_s3_class(m, "tbl_df")
  expect_equal(nrow(m), length(unique(rj$cod_municipio)))
  expect_equal(sum(m$area_ha), sum(rj$area_ha), tolerance = 1e-6)
  expect_false("valor_ha" %in% names(m))
  expect_true(all(c("uf", "ano", "tema", "variavel") %in% names(m)))
  expect_true(all(m$ano == 2020L))
})

test_that("percentual e recalculado com a soma, nao copiado", {
  rj <- rj_cob()
  agro <- rj[rj$class_level_1 == "Farming", ]
  m <- com_malha_mock(agregar_solos_mun(agro, verbose = FALSE))
  expect_equal(nrow(m), 92)
  expect_equal(m$pct_area_municipio, 100 * m$area_ha / m$area_total_ha, tolerance = 1e-9)
  p <- m[m$municipio == "Paraty", ]
  expect_true(p$pct_area_municipio < p$pct_area_municipio + 1)
  expect_true(abs(p$pct_area_municipio - 100 * 6323.17 / 93565.39) < 0.01)
})

test_that("avisa colunas meta com varios valores e aceita `por`", {
  rj <- rj_cob()
  expect_warning(agregar_solos_mun(rj, verbose = FALSE), class = "solosR_agregar_multivalor")
  expect_silent(com_malha_mock(agregar_solos_mun(rj, avisar = FALSE, verbose = FALSE)))
  d <- rbind(transform(rj, ano = 2019L), rj)
  m <- com_malha_mock(agregar_solos_mun(d, por = c("cod_municipio", "municipio", "ano"),
                                       verbose = FALSE))
  expect_equal(nrow(m), 92 * 2)
  expect_equal(sort(unique(m$ano)), c(2019L, 2020L))
})

test_that("primeiro valor nao NA e mantido nas colunas meta", {
  d <- data.frame(cod_municipio = c("3304557", "3304557", "3303807"),
                  municipio = c("Rio de Janeiro", "Rio de Janeiro", "Paraty"),
                  uf = c(NA, "RJ", "RJ"), bioma = "Mata Atlantica",
                  valor_ha = c(10, 20, 5), stringsAsFactors = FALSE)
  m <- agregar_solos_mun(d, verbose = FALSE)
  expect_equal(m$uf, c("RJ", "RJ"))
  expect_true("valor_ha" %in% names(m))
  expect_equal(sort(m$valor_ha), c(5, 30))
  expect_equal(names(m)[1:2], c("cod_municipio", "municipio"))
})

test_that("entrada vazia, sf e verbose", {
  expect_warning(agregar_solos_mun(data.frame(cod_municipio = character(0),
                                              municipio = character(0),
                                              valor_ha = numeric(0))),
                 class = "solosR_vazio")
  rj <- rj_cob()
  s <- com_malha_mock(juntar_geometria(rj[rj$municipio == "Paraty", ], srid = 4674L))
  expect_warning(m <- agregar_solos_mun(s, verbose = FALSE),
                 class = "solosR_geometria_descartada")
  expect_false(inherits(m, "sf"))
  expect_message(com_malha_mock(agregar_solos_mun(rj[1:5, ], verbose = FALSE)), NA)
  expect_error(agregar_solos_mun(rj, col_soma = "nao_existe"), class = "solosR_arg")
  expect_error(agregar_solos_mun(rj, por = "nao_existe"), class = "solosR_arg")
})

test_that("funciona no pipe com dplyr", {
  skip_if_not_installed("dplyr")
  rj <- rj_cob()
  m <- rj |>
    dplyr::filter(class_level_1 == "Farming") |>
    agregar_solos_mun(verbose = FALSE)
  expect_equal(nrow(m), 92)
  expect_true(all(m$class_level_1 == "Farming"))
})
