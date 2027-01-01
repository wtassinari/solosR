dados_rj_grupo <- function() {
  arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
  baixar_solos(variavel = "cobertura_30m", uf = "RJ", periodo = c(2015, 2020),
               arquivos = arq, verbose = FALSE)
}

test_that("calcular_percentual_grupo() soma classes e respeita o denominador", {
  dados <- dados_rj_grupo()
  g <- suppressWarnings(com_malha_mock(calcular_percentual_grupo(
    dados, ano = 2020, grupos = list(
      "Florestas" = "Forest",
      "Vegetacao nativa" = c("Forest", "Herbaceous and Shrubby Vegetation")))))

  rio <- g[g$cod_municipio == "3304557", ]
  expect_equal(nrow(rio), 2L)
  expect_true(all(c("grupo", "area_ha", "area_total_ha", "pct_area_municipio",
                    "n_classes") %in% names(g)))
  # vegetação nativa >= floresta, e % coerente com as áreas
  vn <- rio[rio$grupo == "Vegetacao nativa", ]
  fl <- rio[rio$grupo == "Florestas", ]
  expect_gte(vn$area_ha, fl$area_ha)
  expect_equal(vn$pct_area_municipio, 100 * vn$area_ha / area_mock("3304557"))
  expect_true(all(g$pct_area_municipio >= 0 & g$pct_area_municipio <= 100, na.rm = TRUE))
})

test_that("a soma dos grupos do nível 1 bate com a soma das classes", {
  dados <- dados_rj_grupo()
  pct <- suppressWarnings(com_malha_mock(
    calcular_percentual_municipal(dados, ano = 2020, uf = "RJ", nivel = 1)))
  total_classes <- aggregate(area_ha ~ cod_municipio, data = pct, FUN = sum, na.rm = TRUE)
  g <- suppressWarnings(com_malha_mock(calcular_percentual_grupo(
    dados, ano = 2020, uf = "RJ",
    grupos = list("Natural" = c("Forest", "Herbaceous and Shrubby Vegetation"),
                  "Antropica" = c("Farming", "Non vegetated area"),
                  "Agua" = "Water"))))
  total_grupos <- aggregate(area_ha ~ cod_municipio, data = g, FUN = sum, na.rm = TRUE)
  m <- merge(total_classes, total_grupos, by = "cod_municipio")
  expect_equal(m$area_ha.x, m$area_ha.y, tolerance = 1e-6)
})

test_that("calcular_percentual_grupo() aceita periodo e nomes em português", {
  dados <- dados_rj_grupo()
  g <- suppressWarnings(com_malha_mock(calcular_percentual_grupo(
    dados, periodo = c(2015, 2020), uf = "RJ", grupos = c("Pastagem" = "Pastagem"),
    coluna = "classe_pt")))
  expect_setequal(unique(g$ano), 2015:2020)
  expect_equal(nrow(g), 6 * length(unique(g$cod_municipio)))  # 1 grupo x 6 anos
})

test_that("classe inexistente gera aviso com classe própria", {
  dados <- dados_rj_grupo()
  expect_warning(
    suppressWarnings(
      com_malha_mock(calcular_percentual_grupo(dados, ano = 2020, grupos = "Floresta")),
      classes = "solosR_sem_malha"),
    class = "solosR_grupo_ausente")
})

test_that("calcular_percentual_municipal() aceita periodo", {
  dados <- dados_rj_grupo()
  p <- suppressWarnings(com_malha_mock(
    calcular_percentual_municipal(dados, periodo = c(2018, 2020), uf = "RJ", nivel = 1)))
  expect_setequal(unique(p$ano), 2018:2020)
})
