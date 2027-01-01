# Condições, mensagens e utilidades de texto ------------------------------

# Lança um erro do pacote com classe própria
# ("solosR_<tipo>", "solosR_error", "error", "condition"), construído com
# cli::cli_abort() para permitir interpolação e pluralização.
erro <- function(tipo, msg, ..., call = rlang::caller_env()) {
  classe <- if (startsWith(tipo, "solosR_")) tipo else paste0("solosR_", tipo)
  msg <- paste(msg, collapse = "\n")
  cli::cli_abort(c("x" = msg), class = c(classe, "solosR_error"),
                 call = call, .envir = parent.frame())
}

# Aviso do pacote (classe "solosR_warning").
aviso <- function(msg, ..., class = NULL, .envir = rlang::caller_env()) {
  cli::cli_warn(c("!" = paste(msg, collapse = "\n")),
                class = c(class, "solosR_warning"), .envir = .envir)
}

# Mensagem informativa (respeita option(solosR.verbose = FALSE)).
info <- function(...) {
  if (isFALSE(getOption("solosR.verbose", TRUE))) return(invisible(NULL))
  cli::cli_inform(c("i" = paste0(...)))
  invisible(NULL)
}

# Roda `codigo` respeitando o `verbose` da chamada: `verbose = FALSE` silencia
# as mensagens de progresso mesmo com options(solosR.verbose = TRUE).
# A opção é restaurada quando a função que chamou respeitar_verbose() sair.
respeitar_verbose <- function(verbose) {
  if (isFALSE(verbose) || isFALSE(getOption("solosR.verbose", TRUE))) {
    old <- options(solosR.verbose = FALSE)
    withr::defer(options(old), envir = parent.frame())
  }
  invisible(NULL)
}

# Versão que executa um bloco: com_verbose(verbose, { ... }).
com_verbose <- function(verbose, codigo) {
  respeitar_verbose(verbose)
  codigo
}

# Mensagem de etapa ("Etapa 2/4 [fonte]: ..."), mostrada quando `verbose = TRUE`.
etapa <- function(n, total, rotulo = NULL, ..., ativa = TRUE) {
  if (!isTRUE(ativa)) return(invisible(NULL))
  r <- if (is.null(rotulo)) "" else paste0(" [", rotulo, "]")
  info(paste0("Etapa ", n, "/", total, r, ": ", paste0(...)))
  invisible(NULL)
}

# Formata tamanho de arquivo.
fmt_bytes <- function(x) {
  if (is.na(x)) return("tamanho desconhecido")
  if (x >= 1024^3) return(sprintf("%.1f GB", x / 1024^3))
  if (x >= 1024^2) return(sprintf("%.1f MB", x / 1024^2))
  if (x >= 1024) return(sprintf("%.0f KB", x / 1024))
  paste0(x, " B")
}

# Indica que o dado existe, mas não como tabela municipal.
info_nao_tabular <- function(f, ..., .envir = rlang::caller_env()) {
  cli::cli_inform(
    c("i" = paste0("{.strong ", f$variavel, "} ({.field ", f$status, "}): n\u00e3o h\u00e1 tabela municipal do MapBiomas."),
      " " = paste0("Rota de acesso documentada: ", f$rota)),
    .envir = .envir)
  invisible(NULL)
}

# Formata número com separador de milhar brasileiro.
fmt_num <- function(x, digitos = 2) {
  format(round(x, digitos), big.mark = ".", decimal.mark = ",",
         scientific = FALSE, trim = TRUE, drop0trailing = TRUE)
}

# Barra de progresso simples (base R, sem dependências).
barra_progresso <- function(n, titulo = NULL) {
  ativa <- interactive() && n > 1 && !isFALSE(getOption("solosR.progresso", TRUE))
  if (!ativa) {
    return(list(inc = function(...) invisible(NULL), fim = function() invisible(NULL)))
  }
  if (!is.null(titulo)) message(titulo)
  pb <- utils::txtProgressBar(min = 0, max = n, style = 3, width = 60)
  i <- 0L
  list(
    inc = function(msg = NULL) { i <<- i + 1L; utils::setTxtProgressBar(pb, i); invisible(NULL) },
    fim = function() { close(pb); invisible(NULL) }
  )
}

# `%||%` sem dependência do rlang.
`%||%` <- function(x, y) if (is.null(x)) y else x
