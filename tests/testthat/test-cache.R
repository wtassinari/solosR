test_that("diretorio_cache_solos cria a estrutura padrão", {
  cd <- diretorio_cache_solos(tempfile("cache_solosR"))
  expect_true(all(dir.exists(file.path(cd, c("brutos", "planilhas", "parquet", "area_municipal")))))
  expect_equal(diretorio_cache_solos(cd), normalizePath(cd, mustWork = FALSE))
})

test_that("catálogo e histórico são gravados e lidos", {
  cd <- diretorio_cache_solos(tempfile("cache_solosR"))
  expect_equal(nrow(ler_catalogo(cd)), 0)
  expect_equal(nrow(ler_atualizacoes(cd)), 0)
  expect_true(is.na(ultima_atualizacao_solos(cache_dir = cd)))

  solosR:::gravar_catalogo(cd, "cobertura_30m", "a.xlsx", "http://x", n_linhas = 10L,
                           n_municipios = 1L, ano_inicio = 1985L, ano_fim = 2025L)
  solosR:::registrar_atualizacao(cd, "cobertura_30m", "http://x", "a.xlsx", n_linhas = 10L)
  cat <- ler_catalogo(cd)
  expect_equal(cat$fonte_id, "cobertura_30m")
  expect_s3_class(cat$data_atualizacao, "POSIXct")
  expect_equal(ultima_atualizacao_solos(cache_dir = cd), Sys.Date())
  expect_equal(ultima_atualizacao_solos(fonte = "area_queimada_cobertura", cache_dir = cd), as.Date(NA))

  # regravar a mesma fonte substitui o registro (não duplica)
  solosR:::gravar_catalogo(cd, "cobertura_30m", "b.xlsx", "http://y", n_linhas = 20L)
  expect_equal(nrow(ler_catalogo(cd)), 1)
})

test_that("limpar_cache_solos apaga o conteúdo", {
  cd <- diretorio_cache_solos(tempfile("cache_solosR"))
  writeLines("x", file.path(cd, "catalogo.csv"))
  expect_true(limpar_cache_solos(cd, confirmar = FALSE))
  expect_false(file.exists(file.path(cd, "catalogo.csv")))
})

test_that("info_base_solos funciona com cache vazio", {
  cd <- diretorio_cache_solos(tempfile("cache_solosR"))
  expect_output(t <- info_base_solos(cd), "vazio")
  expect_equal(nrow(t), 0)
})
