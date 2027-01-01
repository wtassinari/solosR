test_that("eh_planilha() distingue xlsx (zip OOXML) de zip de planilhas", {
  skip_if(Sys.which("zip") == "", "zip não disponível")
  td <- withr::local_tempdir()

  # xlsx mínimo: zip com [Content_Types].xml e xl/workbook.xml
  xl <- file.path(td, "xl"); dir.create(xl)
  writeLines("<?xml version='1.0'?>", file.path(td, "[Content_Types].xml"))
  writeLines("<?xml version='1.0'?>", file.path(xl, "workbook.xml"))
  wd <- setwd(td); on.exit(setwd(wd), add = TRUE)
  utils::zip("planilha.xlsx", c("[Content_Types].xml", "xl/workbook.xml"), flags = "-qr")
  unlink(c("[Content_Types].xml", "xl"), recursive = TRUE)

  # zip do site: planilhas dentro de uma pasta
  dir.create("conteudo")
  file.copy(file.path(td, "planilha.xlsx"), file.path("conteudo", "MAPBIOMAS-X-MUNICIPALITIES.xlsm"))
  utils::zip("pacote.zip", "conteudo", flags = "-qr")

  expect_true(eh_zip("planilha.xlsx"))
  expect_true(eh_planilha("planilha.xlsx"))
  expect_true(eh_zip("pacote.zip"))
  expect_false(eh_planilha("pacote.zip"))
  expect_false(eh_zip(tempfile(fileext = ".txt")))
})

test_that("extrair_planilha() aceita xlsx direto sem tentar descompactar", {
  arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
  skip_if(arq == "", "fixture ausente")
  td <- withr::local_tempdir()
  f <- tibble::tibble(id = "x", variavel = "x", padrao_arquivo = NA_character_)
  r <- extrair_planilha(arq, f, td, verbose = FALSE)
  expect_identical(normalizePath(r$planilha), normalizePath(arq))
})

test_that("o padrão do zip da água escolhe MUNICIPALITIES e não PRIORITY_MUNICIPALITIES", {
  cat <- catalogo_fontes()
  p <- cat$padrao_arquivo[cat$id == "superficie_agua"]
  nomes <- c("5-MAPBIOMAS-BRAZIL-WATER-COLLECTION_5-PRIORITY_MUNICIPALITIES.xlsm",
             "5-MAPBIOMAS-BRAZIL-WATER-COLLECTION_5-MUNICIPALITIES.xlsm",
             "5-MAPBIOMAS-BRAZIL-WATER-COLLECTION_5-STATES.xlsm")
  expect_identical(nomes[grepl(p, nomes)],
                   "5-MAPBIOMAS-BRAZIL-WATER-COLLECTION_5-MUNICIPALITIES.xlsm")
})
