# Opções do pacote ao carregar --------------------------------------------
#
# solosR.verbose   (TRUE)  mensagens informativas
# solosR.progresso (TRUE)  barra de progresso interativa
# solosR.cache_dir (NULL)  diretório do cache
# solosR.funcao_area (NULL) função alternativa para obter a malha (testes)

.onLoad <- function(libname, pkgname) {
  op <- options()
  padrao <- list(solosR.verbose = TRUE, solosR.progresso = TRUE)
  novo <- padrao[!names(padrao) %in% names(op)]
  if (length(novo)) options(novo)
  invisible()
}

# Ambiente interno do pacote (cache em mem\u00e3o da legenda)
LEGENDA <- new.env(parent = emptyenv())
