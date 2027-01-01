# Gera o bloco de exemplos do README.md (/tmp/readme/exemplos.md).
# Uso: Rscript data-raw/gerar_exemplos.R (depois cole o arquivo no README).
# Requer internet na primeira vez (downloads ficam no cache) e geobr.

suppressPackageStartupMessages(library(solosR))
options(solosR.verbose = FALSE)
dir_saida <- Sys.getenv("SOLOSR_README_DIR", "/tmp/readme")
dir.create(dir_saida, showWarnings = FALSE)

fmt <- function(x, d = 1) {
  ifelse(is.na(x), "—", formatC(round(x, d), big.mark = ".", decimal.mark = ",",
                                format = "f", big.interval = 3L, digits = d))
}
tbl_md <- function(d) {
  d[] <- lapply(d, function(x) {
    if (is.numeric(x) && all(is.na(x) | x == round(x))) x <- as.character(as.integer(x))
    if (is.numeric(x)) fmt(x) else ifelse(is.na(x), "—", as.character(x))
  })
  esc <- function(x) gsub("|", "\\|", x, fixed = TRUE)
  linhas <- c(paste0("| ", paste(names(d), collapse = " | "), " |"),
              paste0("|", paste(rep(":---", ncol(d)), collapse = "|"), "|"))
  for (i in seq_len(nrow(d))) {
    linhas <- c(linhas, paste0("| ", paste(esc(as.character(unlist(d[i, ]))), collapse = " | "), " |"))
  }
  paste(linhas, collapse = "\n")
}

# Percentual por grupo (nível 1) somando os municípios do estado -------------
pct_estado <- function(dados, uf, anos, ano_malha = NULL) {
  d <- dados[dados$ano %in% anos, ]
  p <- calcular_percentual_municipal(d, uf = uf, nivel = 1, ano_malha = ano_malha)
  mun <- unique(p[, c("ano", "cod_municipio", "area_total_ha")])
  tot <- aggregate(area_ha ~ ano + class_level_1, data = p, FUN = sum, na.rm = TRUE)
  tot <- merge(tot, aggregate(area_total_ha ~ ano, data = mun, FUN = sum, na.rm = TRUE),
               by = "ano")
  tot$pct <- 100 * tot$area_ha / tot$area_total_ha
  w <- reshape(tot[, c("ano", "class_level_1", "pct")], idvar = "ano", timevar = "class_level_1",
               direction = "wide")
  names(w) <- sub("^pct\\.", "% ", names(w))
  w <- w[, c("ano", intersect(c("% Forest", "% Herbaceous and Shrubby Vegetation", "% Farming",
                                "% Non vegetated area", "% Water"), names(w)))]
  w
}

n_mun <- function(dados, uf, ano) {
  p <- dados[dados$ano == ano & dados$uf == uf, ]
  length(unique(p$cod_municipio))
}

blocos <- character()

# 1. Roraima: cobertura 2010 x 2020 ----------------------------------------
rr <- baixar_solos(variavel = "cobertura_30m", uf = "RR", periodo = c(2010, 2020))
rr_t <- pct_estado(rr, "RR", c(2010, 2020), ano_malha = 2020)
blocos <- c(blocos, sprintf(
  "### Roraima: como o estado mudou entre 2010 e 2020\n\n```r\nrr <- baixar_solos(variavel = \"cobertura_30m\", uf = \"RR\", periodo = c(2010, 2020))\nrr_pct <- calcular_percentual_municipal(rr, uf = \"RR\", nivel = 1, ano_malha = 2020)\n\n# área de cada grupo no estado (soma dos %d municípios) e %% do território\nmun_rr <- unique(rr_pct[, c(\"ano\", \"cod_municipio\", \"area_total_ha\")])\nestado <- aggregate(area_ha ~ ano + class_level_1, data = rr_pct, FUN = sum, na.rm = TRUE)\nestado <- merge(estado, aggregate(area_total_ha ~ ano, data = mun_rr, FUN = sum))\ntransform(estado, pct_area_estado = round(100 * area_ha / area_total_ha, 1))\n```\n\nPercentual do território de Roraima por grupo (%d municípios):\n\n%s",
  n_mun(rr, "RR", 2020), n_mun(rr, "RR", 2020), tbl_md(rr_t)))

# 2. São Paulo: cobertura 2020 ---------------------------------------------
sp <- baixar_solos(variavel = "cobertura_30m", uf = "SP", ano = 2020)
sp_p <- calcular_percentual_municipal(sp, uf = "SP", nivel = 2, ano_malha = 2020)
agri <- sp_p[sp_p$class_level_2 %in% c("Agriculture", "Pasture"), ]
agri_top <- agri[agri$class_level_2 == "Agriculture", ]
agri_top <- agri_top[order(-agri_top$pct_area_municipio), c("municipio", "pct_area_municipio")]
agri_top <- head(agri_top, 5)
names(agri_top) <- c("Município", "% de lavoura (nível 2: Agriculture)")
blocos <- c(blocos, sprintf(
  "### São Paulo: onde ficam as lavouras\n\n```r\nsp <- baixar_solos(variavel = \"cobertura_30m\", uf = \"SP\", ano = 2020)\nsp_pct <- calcular_percentual_municipal(sp, uf = \"SP\", nivel = 2)\n\n# municípios com maior %% de lavoura (Agriculture = soja, cana, café...)\nsubset(sp_pct, class_level_2 == \"Agriculture\") |>\n  (function(d) d[order(-d$pct_area_municipio), c(\"municipio\", \"pct_area_municipio\")])() |>\n  head(5)\n```\n\n%s",
  tbl_md(agri_top)))

# 3. Minas Gerais: mineração --------------------------------------------------
mg_min <- baixar_solos(variavel = "mineracao", uf = "MG", ano = 2020)
mg_mp <- calcular_percentual_municipal(mg_min, uf = "MG", nivel = 1, ano_malha = 2020)
mg_tot <- aggregate(area_ha ~ municipio + class_level_1, data = mg_mp, FUN = sum, na.rm = TRUE)
mg_tot <- mg_tot[order(-mg_tot$area_ha), ]
mg_tot <- head(mg_tot, 5)
names(mg_tot) <- c("Município", "Atividade", "Área (ha)")
blocos <- c(blocos, sprintf(
  "### Minas Gerais: mineração em 2020\n\n```r\nmg <- baixar_solos(variavel = \"mineracao\", uf = \"MG\", ano = 2020)\nmg_pct <- calcular_percentual_municipal(mg, uf = \"MG\", nivel = 1)\n\n# municípios com maior área de mineração (Garimpo ou Industrial)\naggregate(area_ha ~ municipio + class_level_1, data = mg_pct, FUN = sum, na.rm = TRUE) |>\n  (function(d) head(d[order(-d$area_ha), ], 5))()\n```\n\n%s",
  tbl_md(mg_tot)))

# 4. RJ: fogo, desmatamento e água -------------------------------------------
rj_q <- baixar_solos(variavel = "area_queimada_cobertura", uf = "RJ", periodo = 2015:2020)
rj_qp <- calcular_percentual_municipal(rj_q, uf = "RJ", nivel = 1)
q_ano <- aggregate(area_ha ~ ano, data = rj_qp, FUN = sum, na.rm = TRUE)
q_mun <- unique(rj_qp[, c("ano", "cod_municipio", "area_total_ha")])
q_ano$area_total_ha <- aggregate(area_total_ha ~ ano, data = q_mun, FUN = sum)$area_total_ha
q_ano$pct <- 100 * q_ano$area_ha / q_ano$area_total_ha
names(q_ano) <- c("Ano", "Área queimada (ha)", "Área do RJ (ha)", "% do RJ")

blocos <- c(blocos, sprintf(
  "### Rio de Janeiro: queimadas de 2015 a 2020\n\n```r\nrj_q <- baixar_solos(variavel = \"area_queimada_cobertura\", uf = \"RJ\", periodo = 2015:2020)\nrj_qp <- calcular_percentual_municipal(rj_q, uf = \"RJ\", nivel = 1)\n\n# total queimado no estado por ano (soma das classes)\naggregate(area_ha ~ ano, data = rj_qp, FUN = sum, na.rm = TRUE)\n# quanto disso foi em floresta\naggregate(area_ha ~ ano, data = rj_qp, FUN = sum, subset = class_level_1 == \"Forest\")\n```\n\nA área queimada vem separada pela cobertura que pegou fogo (nível 1); para o total do estado, some as classes. O mesmo pixel pode queimar mais de uma vez no ano, então em municípios pequenos a soma pode passar de 100%%. Resultado (%d municípios):\n\n%s",
  n_mun(rj_q, "RJ", 2020), tbl_md(q_ano)))

rj_d <- baixar_solos(variavel = "desmatamento", uf = "RJ", periodo = 2010:2020)
rj_dp <- calcular_percentual_municipal(rj_d, uf = "RJ", nivel = 1)
d_ano <- aggregate(area_ha ~ ano, data = rj_dp, FUN = sum, na.rm = TRUE)
mun_d <- unique(rj_dp[, c("ano", "cod_municipio", "area_total_ha")])
d_ano$area_total_ha <- aggregate(area_total_ha ~ ano, data = mun_d, FUN = sum)$area_total_ha
d_ano$pct <- 100 * d_ano$area_ha / d_ano$area_total_ha
d_ano$ha <- fmt(d_ano$area_ha, 0)
d_top <- rj_dp[order(-rj_dp$area_ha), c("municipio", "ano", "area_ha", "pct_area_municipio")]
d_top <- head(d_top, 5)
names(d_top) <- c("Município", "Ano", "Desmatamento (ha)", "% do município")
blocos <- c(blocos, sprintf(
  "### Rio de Janeiro: perda de vegetação nativa (desmatamento)\n\n```r\nrj_d <- baixar_solos(variavel = \"desmatamento\", uf = \"RJ\", periodo = 2010:2020)\nrj_dp <- calcular_percentual_municipal(rj_d, uf = \"RJ\", nivel = 1)\n\n# total por ano e os municípios com maior perda em 2020\naggregate(area_ha ~ ano, data = rj_dp, FUN = sum, na.rm = TRUE)\nsubset(rj_dp, ano == 2020) |>\n  (function(d) head(d[order(-d$area_ha), c(\"municipio\", \"area_ha\", \"pct_area_municipio\")], 5))()\n```\n\nTotal de vegetação nativa perdida no RJ (ha) por ano:\n\n%s\n\nMaiores perdas municipais (todos os anos):\n\n%s",
  tbl_md(data.frame(Ano = d_ano$ano, `Desmatamento (ha)` = d_ano$ha, check.names = FALSE)),
  tbl_md(d_top)))

rj_w <- baixar_solos(variavel = "superficie_agua", uf = "RJ", periodo = c(2010, 2020))
rj_wp <- calcular_percentual_municipal(rj_w, uf = "RJ", ano_malha = 2020)
w_ano <- aggregate(area_ha ~ ano, data = rj_wp, FUN = sum, na.rm = TRUE)
w_mun <- unique(rj_wp[, c("ano", "cod_municipio", "area_total_ha")])
w_ano$area_total_ha <- aggregate(area_total_ha ~ ano, data = w_mun, FUN = sum)$area_total_ha
w_ano$pct <- 100 * w_ano$area_ha / w_ano$area_total_ha
w_top <- rj_wp[rj_wp$ano == 2020, ]
w_top <- head(w_top[order(-w_top$pct_area_municipio), c("municipio", "area_ha", "pct_area_municipio")], 5)
names(w_top) <- c("Município", "Superfície de água 2020 (ha)", "% do município")
names(w_ano) <- c("Ano", "Superfície de água (ha)", "Área do RJ (ha)", "% do RJ")
blocos <- c(blocos, sprintf(
  "### Rio de Janeiro: superfície de água (Coleção 5, 2010 a 2020)\n\n```r\nrj_w <- baixar_solos(variavel = \"superficie_agua\", uf = \"RJ\", periodo = c(2010, 2020))  # 2010 a 2020\nrj_wp <- calcular_percentual_municipal(rj_w, uf = \"RJ\")\naggregate(area_ha ~ ano, data = rj_wp, FUN = sum, na.rm = TRUE)\n```\n\n%s\n\nMunicípios com maior proporção de água em 2020 (lagos, represas e reservatórios; o oceano fica fora da máscara):\n\n%s",
  tbl_md(w_ano), tbl_md(w_top)))

# 5. Um único município --------------------------------------------------------
mun <- baixar_solos(variavel = "cobertura_30m", cod_municipio = "3304557", periodo = c(2015, 2020))
mun_p <- calcular_percentual_municipal(mun, ano = 2020, nivel = 1)
mun_t <- aggregate(area_ha ~ class_level_1, data = mun_p, FUN = sum, na.rm = TRUE)
mun_t <- mun_t[order(-mun_t$area_ha), ]
mun_t$pct <- 100 * mun_t$area_ha / unique(mun_p$area_total_ha)[1]
names(mun_t) <- c("Grupo (nível 1)", "Área (ha)", "% do município")
blocos <- c(blocos, sprintf(
  "### Um único município: Rio de Janeiro (código IBGE 3304557)\n\n```r\nrio <- baixar_solos(variavel = \"cobertura_30m\", cod_municipio = \"3304557\", periodo = c(2015, 2020))\nrio_pct <- calcular_percentual_municipal(rio, ano = 2020, nivel = 1)\n```\n\n%s",
  tbl_md(mun_t)))

writeLines(paste0("\n", blocos), file.path(dir_saida, "exemplos.md"), useBytes = FALSE)
cat("OK\n")
