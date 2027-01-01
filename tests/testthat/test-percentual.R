# Percentual sobre a área total do município (com malha mock)

dados_rj <- function() {
  solosR:::padronizar_tabela(ler_fixture("cobertura_col11_min.csv"), fonte("cobertura_30m"))
}

test_that("area_municipal_solos usa a função injetada e converte km2 em ha", {
  a <- com_malha_mock(area_municipal_solos("RJ", ano = 2020))
  expect_equal(a$area_total_ha, 120000)
  expect_equal(a$area_km2 * 100, a$area_total_ha)
  expect_error(area_municipal_solos("ZZ"), class = "solosR_uf_invalida")
})

test_that("pct_area_municipio = 100 * area_ha / area_total_ha", {
  p <- com_malha_mock(calcular_percentual_municipal(dados_rj(), ano = 2020, uf = "RJ", nivel = 0))
  p <- p[order(p$class_level_0), ]
  # nível 0: Natural (Forest + Water) e Antropic (Farming + Urban)
  nat <- p[p$class_level_0 == "Natural", ]
  ant <- p[p$class_level_0 == "Antropic", ]
  expect_equal(nat$area_ha, 29900.25 + 510)
  expect_equal(nat$pct_area_municipio, 100 * (29900.25 + 510) / 120000)
  expect_equal(ant$area_ha, 10050 + 40100 + 12.5)
  # soma dos percentuais <= 100
  expect_lte(sum(p$pct_area_municipio), 100 + 1e-9)
  expect_true(all(p$situacao == "ok"))
})

test_that("pct_dentro_tema é a participação dentro da classe mãe", {
  p <- com_malha_mock(calcular_percentual_municipal(dados_rj(), ano = 2020, nivel = 3))
  pasto <- p[p$class_level_2 == "Pasture", ]
  agric <- p[p$class_level_2 == "Agriculture", ]
  lavoura <- p[p$class_level_3 == "Temporary Crop", ]
  expect_equal(pasto$area_pai_ha, 10050 + 12.5)               # dentro de Farming
  expect_equal(pasto$pct_dentro_tema, 100 * 10050 / (10050 + 12.5))
  expect_equal(agric$area_pai_ha, 12.5)               # Temporary Crop dentro de Agriculture
  expect_equal(lavoura$area_pai_ha, 12.5)
  expect_equal(lavoura$pct_dentro_tema, 100)
})

test_that("nível 4 mantém a soma das classes igual à área mapeada", {
  d <- dados_rj()
  p4 <- com_malha_mock(calcular_percentual_municipal(d, ano = 2020, nivel = 4))
  expect_equal(sum(p4$area_ha), sum(d$valor_ha[d$ano == 2020]))
  # todas as linhas têm o mesmo denominador
  expect_equal(unique(p4$area_total_ha), 120000)
})

test_that("auditoria sinaliza divergência entre soma das classes e malha", {
  # soma das classes (80.572,75 ha) é 32,9% menor que a malha mock (120.000 ha)
  p <- com_malha_mock(calcular_percentual_municipal(dados_rj(), ano = 2020, nivel = 1,
                                                    tolerancia = 2))
  expect_equal(unique(p$soma_classes_ha), 29900.25 + 510 + 10050 + 40100 + 12.5)
  expect_true(all(p$auditoria == "divergente"))
  p2 <- com_malha_mock(calcular_percentual_municipal(dados_rj(), ano = 2020, nivel = 1,
                                                     tolerancia = 50))
  expect_true(all(p2$auditoria == "ok"))
})

test_that("município sem malha fica NA com aviso solosR_sem_malha", {
  d <- dados_rj()
  d$cod_municipio <- "3399999"   # código inexistente na malha mock
  expect_warning(
    p <- com_malha_mock(calcular_percentual_municipal(d, ano = 2020, nivel = 0)),
    class = "solosR_sem_malha")
  expect_true(all(is.na(p$pct_area_municipio)))
  expect_true(all(p$situacao == "sem_malha"))
})

test_that("área total zero não gera Inf (situacao area_zero)", {
  malha_zero <- function(uf, ano_malha = NULL, geometria = FALSE) {
    data.frame(cod_municipio = "3304557", municipio = "Rio de Janeiro", uf = "RJ",
               area_total_ha = 0, stringsAsFactors = FALSE)
  }
  p <- withr::with_options(list(solosR.funcao_area = malha_zero),
                           calcular_percentual_municipal(dados_rj(), ano = 2020, nivel = 0))
  expect_true(all(is.na(p$pct_area_municipio)))
  expect_false(any(is.infinite(p$pct_area_municipio)))
  expect_true(all(p$situacao == "area_zero"))
})

test_that("percentual acima de 100% gera aviso solosR_pct_acima", {
  malha_pequena <- function(uf, ano_malha = NULL, geometria = FALSE) {
    data.frame(cod_municipio = "3304557", municipio = "Rio de Janeiro", uf = "RJ",
               area_total_ha = 30000, stringsAsFactors = FALSE)
  }
  expect_warning(
    p <- withr::with_options(list(solosR.funcao_area = malha_pequena),
                             calcular_percentual_municipal(dados_rj(), ano = 2020, nivel = 4)),
    class = "solosR_pct_acima")
  expect_true(max(p$pct_area_municipio) > 100)
})

test_that("area_ref = 'fonte' usa a soma das classes como denominador", {
  p <- com_malha_mock(calcular_percentual_municipal(dados_rj(), ano = 2020, nivel = 0,
                                                    area_ref = "fonte"))
  expect_equal(unique(p$area_total_ha), 29900.25 + 510 + 10050 + 40100 + 12.5)
  expect_equal(sum(p$pct_area_municipio), 100)
})

test_that("NAs em valor_ha são tratados como zero", {
  d <- dados_rj()
  d$valor_ha[d$classe_id == "33" & d$ano == 2020] <- NA
  d$valor_ha[d$classe_id == "3" & d$ano == 2020] <- NA
  p <- com_malha_mock(calcular_percentual_municipal(d, ano = 2020, nivel = 4))
  expect_equal(p$area_ha[p$classe_id == "33" & p$ano == 2020], 0)
  expect_equal(p$area_ha[p$classe_id == "3" & p$ano == 2020], 0)
  expect_false(any(is.na(p$pct_area_municipio)))
})

test_that("filtros e validação de argumentos", {
  d <- dados_rj()
  expect_error(calcular_percentual_municipal(d, nivel = 7), class = "solosR_arg")
  expect_error(calcular_percentual_municipal(d[, c("ano", "valor_ha")]), class = "solosR_schema")
  expect_warning(calcular_percentual_municipal(d, uf = "SP"), class = "solosR_vazio")
  expect_error(calcular_percentual_municipal(d, uf = "RJ", cod_municipio = "3550308"),
               class = "solosR_uf_divergente")
})

test_that("dados reais do RJ (fixture 2015-2020) somam 6 anos", {
  arq <- arq_ext("rj_cobertura_30m_col11.xlsx")
  skip_if_not_installed("readxl")
  d <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", periodo = 2015:2020,
                    arquivos = arq, verbose = FALSE)
  expect_equal(sort(unique(d$ano)), 2015:2020)
  expect_true(all(d$uf == "RJ"))
  # malha mock tem só 3 municípios: os demais geram aviso solosR_sem_malha
  expect_warning(p <- com_malha_mock(calcular_percentual_municipal(d, ano = 2020, nivel = 1)),
                 class = "solosR_sem_malha")
  fl <- p[p$class_level_1 == "Forest", ]
  expect_equal(sum(fl$area_ha), 1358601.62, tolerance = 1e-4)
})
