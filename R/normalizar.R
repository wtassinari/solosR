# Normalização de texto, UF, código municipal, anos e classes -------------

# Remove acentos, pontuação e espaços repetidos (mesma implementação do
# desastresR, para manter o comportamento entre os pacotes).
sem_acento <- function(x) {
  x <- as.character(x)
  out <- suppressWarnings(iconv(x, from = "", to = "ASCII//TRANSLIT"))
  falhas <- is.na(out) & !is.na(x)
  if (any(falhas)) {
    out[falhas] <- chartr(
      "\u00e1\u00e0\u00e2\u00e3\u00e4\u00e9\u00e8\u00ea\u00eb\u00ed\u00ec\u00ee\u00ef\u00f3\u00f2\u00f4\u00f5\u00f6\u00fa\u00f9\u00fb\u00fc\u00e7\u00c1\u00c0\u00c2\u00c3\u00c4\u00c9\u00c8\u00ca\u00cb\u00cd\u00cc\u00ce\u00cf\u00d3\u00d2\u00d4\u00d5\u00d6\u00da\u00d9\u00db\u00dc\u00c7\u00f1\u00d1",
      "aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUCnN",
      enc2utf8(x[falhas])
    )
  }
  out <- gsub("['`\u00b4\u2019\u2018]", "", out)
  out <- gsub("[[:space:]]+", " ", out)
  out <- trimws(tolower(out))
  out[is.na(x)] <- NA_character_
  out
}

# Chave de comparação: sem acento, só letras e dígitos.
chave_texto <- function(x) {
  x <- sem_acento(x)
  na <- is.na(x)
  x <- gsub("[^a-z0-9 ]", "", x)
  x <- gsub(" ", "", x)
  x[na] <- NA_character_
  x
}

so_digitos <- function(x) {
  x <- as.character(x)
  out <- gsub("[^0-9]", "", x)
  out[!is.na(x) & out == ""] <- NA_character_
  out[is.na(x)] <- NA_character_
  out
}

# Tabela de UF (sigla, código IBGE e nome) — igual à do desastresR.
UF_TABELA <- data.frame(
  uf = c("AC","AL","AP","AM","BA","CE","DF","ES","GO","MA","MT","MS","MG","PA",
         "PB","PR","PE","PI","RJ","RN","RS","RO","RR","SC","SP","SE","TO"),
  cod_uf_ibge = c(12, 27, 16, 13, 29, 23, 53, 32, 52, 21, 51, 50, 31, 15,
                  25, 41, 26, 22, 33, 24, 43, 11, 14, 42, 35, 28, 17),
  nome = c("Acre","Alagoas","Amap\u00e1","Amazonas","Bahia","Cear\u00e1",
           "Distrito Federal","Esp\u00edrito Santo","Goi\u00e1s","Maranh\u00e3o",
           "Mato Grosso","Mato Grosso do Sul","Minas Gerais","Par\u00e1",
           "Para\u00edba","Paran\u00e1","Pernambuco","Piau\u00ed","Rio de Janeiro",
           "Rio Grande do Norte","Rio Grande do Sul","Rond\u00f4nia","Roraima",
           "Santa Catarina","S\u00e3o Paulo","Sergipe","Tocantins"),
  stringsAsFactors = FALSE
)

#' Normaliza UF
#'
#' Aceita a sigla (`"RJ"`), o nome (`"Rio de Janeiro"`) ou o código IBGE
#' (`33`) e devolve a sigla. Com `silencioso = TRUE`, valores desconhecidos
#' viram `NA` em vez de erro (usado ao comparar colunas de dados).
#'
#' @param uf Vetor de UFs (sigla, nome ou código).
#' @param silencioso Se `TRUE`, UF inválida vira `NA`.
#' @return Vetor de siglas (mesmo tamanho da entrada).
#' @noRd
normalizar_uf <- function(uf, silencioso = FALSE) {
  if (is.null(uf)) return(NULL)
  uf <- as.character(uf)
  chave_nome <- chave_texto(UF_TABELA$nome)
  out <- rep(NA_character_, length(uf))
  for (i in seq_along(uf)) {
    v <- uf[i]
    cand <- toupper(trimws(v))
    if (cand %in% UF_TABELA$uf) { out[i] <- cand; next }
    k <- chave_texto(v)
    j <- which(chave_nome == k)
    if (length(j) == 0 && grepl("^[0-9]{1,2}$", k)) {
      j <- which(UF_TABELA$cod_uf_ibge == as.integer(k))
    }
    if (length(j) == 0) {
      if (isTRUE(silencioso)) next
      erro("solosR_uf_invalida", paste0(
        "UF inv\u00e1lida: \"", v, "\". Use a sigla (\"RJ\"), o nome ",
        "(\"Rio de Janeiro\") ou o c\u00f3digo IBGE (33)."))
    }
    out[i] <- UF_TABELA$uf[j[1]]
  }
  out
}

# Sigla da UF a partir do código IBGE de 7 dígitos.
uf_por_codigo <- function(cod_municipio) {
  cod <- so_digitos(cod_municipio)
  pre <- substr(cod, 1, 2)
  UF_TABELA$uf[match(pre, sprintf("%02d", UF_TABELA$cod_uf_ibge))]
}

#' Padroniza o código do município (7 dígitos IBGE) com checagem de UF
#'
#' Converte números ou texto em texto de 7 dígitos (o IBGE usa zero à
#' esquerda em alguns estados, por isso não usamos `numeric`), remove
#' dígito verificador extra (8 dígitos terminando em 0 são aceitos e
#' cortados) e confere se a UF do código bate com `uf_esperada`.
#'
#' @param x Vetor de códigos (numérico, texto ou fator).
#' @param uf_esperada Sigla(s) de UF que devem conter os municípios.
#' @param origem Texto usado nas mensagens (ex.: nome do arquivo).
#' @return Vetor de caracteres de 7 dígitos; inválidos viram `NA` com aviso.
#' @noRd
padronizar_cod_municipio <- function(x, uf_esperada = NULL, origem = "dados") {
  bruto <- as.character(x)
  cod <- so_digitos(bruto)
  # 8 dígitos com 0 final (erro comum de planilhas)
  oito <- !is.na(cod) & nchar(cod) == 8 & substr(cod, 8, 8) == "0"
  cod[oito] <- substr(cod[oito], 1, 7)
  # notação científica de números (ex.: 1.1e+06)
  susp <- !is.na(cod) & nchar(cod) < 7
  if (any(susp)) {
    cod[susp] <- NA_character_
  }
  ruim <- is.na(cod) | nchar(cod) != 7
  if (any(ruim)) {
    aviso(c("C\u00f3digo(s) de munic\u00edpio inv\u00e1lido(s) em {.file ", origem,
            "}: {.val ", paste(utils::head(unique(bruto[ruim]), 5), collapse = ", "),
            "} ({sum(ruim)} linha(s)) foram descartado(s)."),
          class = "solosR_cod_invalido")
  }
  if (!is.null(uf_esperada) && any(!ruim)) {
    uf_esperada <- normalizar_uf(uf_esperada)
    uf_cod <- uf_por_codigo(cod)
    fora <- !ruim & !is.na(uf_cod) & !(uf_cod %in% uf_esperada)
    if (any(fora)) {
      erro("solosR_uf_divergente", paste0(
        "A UF informada (", paste(uf_esperada, collapse = "/"), ") n\u00e3o bate com ",
        "o c\u00f3digo de munic\u00edpio (", paste(unique(uf_cod[fora]), collapse = "/"),
        "). Confira `uf` e `cod_municipio`."))
    }
  }
  cod
}

#' Converte colunas de ano do MapBiomas em inteiro
#'
#' Aceita `1985`, `"1985"`, `"y1985"` ou `"x1985"` (o `janitor::clean_names()`
#' do datazoom.amazonia gera `x1985`).
#' @noRd
padronizar_ano <- function(x) {
  x <- as.character(x)
  d <- suppressWarnings(as.integer(sub("^[xy]?", "", x)))
  d
}

# Mantém só colunas de ano (y1985, x2020_2021...) de uma tabela larga.
colunas_ano <- function(nms) {
  grepl("^[xy]?[0-9]{4}$", nms)
}

#' Separa o código numérico do rótulo das classes hierárquicas
#'
#' "1.1. Forest Formation" -> codigo "1.1", rotulo "Forest Formation".
#' "3.2.1.2. Sugar cane" -> "3.2.1.2", "Sugar cane".
#' @noRd
separar_codigo_classe <- function(x) {
  x <- as.character(x)
  cod <- sub("^\\s*([0-9]+(?:\\.[0-9]+)*)\\.?\\s*.*$", "\\1", x)
  cod[!grepl("^[0-9]+(\\.[0-9]+)*$", cod)] <- NA_character_
  rot <- sub("^\\s*[0-9]+(?:\\.[0-9]+)*\\.?\\s*", "", x)
  list(codigo = cod, rotulo = rot)
}

# Recorte municipal ---------------------------------------------------------

# Chave do nome do município: sem acento, minúsculas, sem espaços e sem o
# sufixo " - UF" que algumas tabelas usam ("Rio Claro - RJ"). Assim,
# "Angra dos Reis", "ANGRA DOS REIS" e "Angra dos Reis - RJ" dão a mesma chave.
chave_municipio <- function(x) {
  x <- as.character(x)
  x <- sub("\\s*-\\s*[A-Za-z]{2}\\s*$", "", x)
  chave_texto(x)
}

# Prepara o recorte a partir de `cod_municipio` (códigos IBGE) e `municipio`
# (nomes). Códigos de 7 dígitos passados em `municipio` são tratados como
# código. Devolve `cods`, `nomes` (chaves) e `rotulos` (nome original de cada
# chave, para as mensagens).
resolver_recorte <- function(cod_municipio = NULL, municipio = NULL, uf = NULL) {
  cods <- NULL
  if (!is.null(cod_municipio)) {
    cods <- padronizar_cod_municipio(cod_municipio, uf_esperada = uf,
                                     origem = "cod_municipio")
  }
  nomes <- NULL
  rotulos <- NULL
  if (!is.null(municipio)) {
    municipio <- as.character(municipio)
    if (!length(municipio) || anyNA(municipio) || any(!nzchar(trimws(municipio)))) {
      erro("solosR_arg", "`municipio` tem valor vazio ou NA. Passe nomes (\"Paraty\") ou c\u00f3digos (\"3303807\").")
    }
    num <- grepl("^\\s*\\d{7}\\s*$", municipio)
    if (any(num)) {
      cods <- unique(c(cods, padronizar_cod_municipio(municipio[num], uf_esperada = uf,
                                                      origem = "municipio")))
      municipio <- municipio[!num]
    }
    if (length(municipio)) {
      nomes <- chave_municipio(municipio)
      rotulos <- stats::setNames(municipio, nomes)[!duplicated(nomes)]
      nomes <- unique(nomes)
    }
  }
  list(cods = if (length(cods)) cods else NULL, nomes = nomes, rotulos = rotulos)
}

recorte_vazio <- function(r) {
  is.null(r) || (is.null(r$cods) && is.null(r$nomes))
}

# Resolve os nomes pedidos contra os nomes disponíveis na tabela.
# Nome exato > prefixo único (ex.: "Cachoeiras" -> "Cachoeiras de Macacu").
# Devolve as chaves encontradas e avisa sobre as ausentes/ambíguas.
resolver_nomes <- function(disp, nomes, rotulos = NULL, fonte = NULL) {
  rotulos <- rotulos %||% stats::setNames(nomes, nomes)
  disp <- unique(disp[!is.na(disp)])
  sup <- if (is.null(fonte)) "" else paste0(" em \u201c", fonte, "\u201d")
  finais <- character(0)
  ausentes <- character(0)
  for (k in nomes) {
    rot <- unname(rotulos[[k]])
    if (k %in% disp) {
      finais <- c(finais, k)
      next
    }
    cand <- disp[startsWith(disp, k)]
    if (length(cand) == 1L) {
      cli::cli_inform(c("i" = paste0("Munic\u00edpio {.val ", rot,
                                     "} n\u00e3o encontrado pelo nome exato; usando {.val ",
                                     cand, "}.")))
      finais <- c(finais, cand)
    } else if (length(cand) > 1L) {
      aviso(c("{.val {rot}} \u00e9 amb\u00edguo", sup, ": ", paste(utils::head(cand, 10), collapse = ", "), ".",
              "i" = "Use o nome completo ou o c\u00f3digo IBGE de 7 d\u00edgitos."),
            class = "solosR_municipio_ambiguo")
    } else {
      ausentes <- c(ausentes, rot)
    }
  }
  if (length(ausentes)) {
    aviso(c("Munic\u00edpio(s) n\u00e3o encontrado(s)", sup, ": ", paste(ausentes, collapse = ", "), ".",
            "i" = "Acentos e mai\u00fasculas n\u00e3o importam; confira o nome ou passe o c\u00f3digo IBGE (7 d\u00edgitos)."),
          class = "solosR_municipio_ausente")
  }
  finais
}

# Aplica o recorte municipal a uma tabela padronizada. Com códigos e nomes
# juntos, vale a união (tudo o que foi pedido). Linhas sem `municipio`
# (tabelas com só código) ficam com o filtro por nome.
recortar_municipios <- function(d, recorte, fonte = NULL) {
  if (recorte_vazio(recorte) || nrow(d) == 0) return(d)
  cod <- as.character(d$cod_municipio)
  tem_nome <- "municipio" %in% names(d) && any(!is.na(d$municipio))
  ch <- if (tem_nome) chave_municipio(d$municipio) else rep(NA_character_, nrow(d))
  sup <- if (is.null(fonte)) "" else paste0(" em \u201c", fonte, "\u201d")
  mask <- rep(FALSE, nrow(d))
  if (!is.null(recorte$cods)) {
    pedidos <- as.character(recorte$cods[!is.na(recorte$cods)])
    mask <- mask | cod %in% pedidos
    fora <- setdiff(pedidos, cod)
    if (length(fora)) {
      aviso(c("C\u00f3digo(s) IBGE sem dados", sup, ": ", paste(fora, collapse = ", "), "."),
            class = "solosR_municipio_ausente")
    }
  }
  if (!is.null(recorte$nomes) && tem_nome) {
    achados <- resolver_nomes(ch, recorte$nomes, recorte$rotulos, fonte = fonte)
    mask <- mask | (!is.na(ch) & ch %in% achados)
  }
  d[mask, , drop = FALSE]
}
