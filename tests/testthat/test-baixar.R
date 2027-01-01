test_that("baixar_solos lê arquivo manual do RJ (2015-2020)", {
  skip_if_not_installed("readxl")
  arq <- arq_ext("rj_cobertura_30m_col11.xlsx")
  d <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", periodo = c(2015, 2020),
                    arquivos = arq, verbose = FALSE, cache_dir = tempfile("cache"))
  expect_s3_class(d, "tbl_df")
  expect_equal(sort(unique(d$ano)), 2015:2020)
  expect_true(all(d$cod_municipio |> substr(1, 2) == "33"))
  expect_equal(unique(d$tema), "cobertura_e_uso")
  # classe "Forest" = Forest Formation + Mangrove + Wooded Sandbank + Savanna Formation
  expect_setequal(unique(d$class_level_2[d$class_level_1 == "Forest"]),
                  c("Forest Formation", "Mangrove", "Wooded Sandbank Vegetation", "Savanna Formation"))
})

test_that("baixar_solos filtra por ano e por código do município", {
  skip_if_not_installed("readxl")
  arq <- arq_ext("rj_cobertura_30m_col11.xlsx")
  d <- baixar_solos(fonte = "cobertura", ano = 2020, cod_municipio = "3304557",
                    arquivos = arq, verbose = FALSE, cache_dir = tempfile("cache"))
  expect_true(all(d$ano == 2020))
  expect_true(all(d$cod_municipio == "3304557"))
})

test_that("baixar_solos valida UF do código e argumentos", {
  skip_if_not_installed("readxl")
  arq <- arq_ext("rj_cobertura_30m_col11.xlsx")
  expect_error(baixar_solos(variavel = "cobertura_30m", cod_municipio = "3304557", uf = "SP",
                            arquivos = arq, verbose = FALSE, cache_dir = tempfile("cache")),
               class = "solosR_uf_divergente")
  expect_error(baixar_solos(verbose = FALSE), class = "solosR_arg")
  expect_error(baixar_solos(variavel = "cobertura_30m", periodo = 2020), class = "solosR_arg")
})

test_that("anos fora da série geram aviso", {
  skip_if_not_installed("readxl")
  arq <- arq_ext("rj_cobertura_30m_col11.xlsx")
  expect_warning(
    baixar_solos(variavel = "cobertura_30m", periodo = 2019:2022, arquivos = arq,
                 verbose = FALSE, cache_dir = tempfile("cache")),
    class = "solosR_ano_fora")
})

test_that("tabela padronizada é reaproveitada do cache", {
  skip_if_not_installed("readxl")
  cd <- diretorio_cache_solos(tempfile("cache"))
  f <- fonte("cobertura_30m")
  dir.create(caminho_planilha(cd, f), recursive = TRUE, showWarnings = FALSE)
  saveRDS(solosR:::padronizar_tabela(ler_fixture("cobertura_col11_min.csv"), f),
          file.path(caminho_planilha(cd, f), "padronizado.rds"))
  expect_message(d <- solosR:::ler_fonte(f, cd, verbose = TRUE), "cache")
  expect_equal(nrow(d), 10)
})
