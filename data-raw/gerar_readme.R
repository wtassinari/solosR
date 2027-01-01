# Gera os blocos Markdown do README.md (tabelas e resultados reais do RJ).
# Uso: Rscript data-raw/gerar_readme.R  (depois copie os arquivos em /tmp para o README)
# Requer: pacote instalado (ou pkgload::load_all) e internet (geobr, MapBiomas).

suppressPackageStartupMessages(library(solosR))
options(solosR.verbose = FALSE)
dir_saida <- Sys.getenv("SOLOSR_README_DIR", "/tmp/readme")
# Dados reais do RJ: usa o cache do download oficial (ou o arquivo embruto)
rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", periodo = 2015:2020)
cobertura_rj_2020 <- rj[rj$ano == 2020, ]
cobertura_rj_serie <- rj
dir.create(dir_saida, showWarnings = FALSE)

fmt <- function(x, d = 1) {
  ifelse(is.na(x), "—", formatC(round(x, d), big.mark = ".", decimal.mark = ",",
                                format = "f", big.interval = 3L, digits = d))
}
tbl_md <- function(d, alinhar = NULL) {
  d[] <- lapply(d, function(x) {
    if (is.numeric(x) && all(is.na(x) | x == round(x))) x <- as.character(as.integer(x))
    if (is.numeric(x)) fmt(x) else ifelse(is.na(x), "—", x)
  })
  esc <- function(x) gsub("|", "\\|", x, fixed = TRUE)
  linhas <- c(paste0("| ", paste(names(d), collapse = " | "), " |"),
              paste0("|", paste(rep(":---", ncol(d)), collapse = "|"), "|"))
  for (i in seq_len(nrow(d))) {
    linhas <- c(linhas, paste0("| ", paste(esc(as.character(unlist(d[i, ]))), collapse = " | "), " |"))
  }
  paste(linhas, collapse = "\n")
}

# 1. Temas -----------------------------------------------------------------
t <- listar_temas_solos()
t <- t[, c("tema", "titulo", "n_variaveis", "n_estavel", "n_raster_externo", "n_beta")]
names(t) <- c("Tema (`tema`)", "O que cobre", "Variáveis", "Tabela municipal",
              "Raster/GEE", "BETA")
t$`O que cobre` <- c(
  "cobertura 30 m e 10 m, agricultura, pastagem, mineração, urbano, desmatamento, vegetação secundária, infraestrutura",
  "área queimada (anual e mensal), severidade, tamanho de cicatriz, tempo desde o último fogo",
  "superfície de água anual (Coleção 5), frequência, permanência, tempo desde a última ocorrência",
  "fragmentação, borda, fogo, vegetação secundária, distúrbio de dossel, corte seletivo",
  "carbono orgânico do solo, granulometria, textura, pedregosidade",
  "biomassa acima do solo",
  "temperatura, precipitação, qualidade do ar (MP10, MP2,5)",
  "áreas urbanas suscetíveis a deslizamentos e a inundações/enxurradas/alagamentos, segurança hídrica")
writeLines(c("**Os 8 eixos do MapBiomas e o que o solosR faz com cada um** (`listar_temas_solos()`):",
             "", tbl_md(t), "",
             "Só **cobertura e uso**, **fogo** e **água** têm tabela municipal oficial para baixar. Degradação, solo, carbono, atmosfera e risco climático existem só como raster/GEE ou repositório próprio, e o pacote informa a rota em vez de fingir um download."),
           file.path(dir_saida, "temas.md"))

# 2. Variáveis -------------------------------------------------------------
v <- listar_variaveis_solos()
v$url <- ifelse(is.na(v$url), "—", "xlsx/xlsm oficial")
v$url[grepl("drive.google", v$url)] <- "xlsx oficial (Google Drive)"
v$rota <- ifelse(v$status == "estavel", "tabela municipal oficial (baixável)",
          ifelse(v$status == "beta", "BETA: raster/GEE", "raster/GEE/GeoTIFF"))
v$rota[v$variavel %in% c("atmosfera_temperatura", "atmosfera_precipitacao", "atmosfera_qualidade_ar")] <-
  "GEE (ou climateR/sisamR para série diária)"
v$rota[v$variavel == "pastagem_vigor"] <- "raster 30 m (GEE/GeoTIFF)"
v$rota[v$variavel == "carbono_biomassa_acima_solo"] <- "BETA: GEE (CarbonData)"
v <- v[, c("variavel", "tema", "status", "anos", "url", "rota")]
names(v) <- c("`variavel`", "Tema", "Status", "Anos", "Arquivo", "Rota")
writeLines(c("**Catálogo completo** (`listar_variaveis_solos()`):",
             "", tbl_md(v)), file.path(dir_saida, "variaveis.md"))

# 3. Resultados RJ 2020 ----------------------------------------------------
p20 <- calcular_percentual_municipal(cobertura_rj_2020, ano = 2020, uf = "RJ", nivel = 1,
                                     ano_malha = 2020)
est <- aggregate(cbind(area_ha, area_total_ha, soma_classes_ha) ~ class_level_1, data = p20,
                 FUN = sum, na.rm = TRUE)
est$classe_pt <- c(Forest = "Floresta nativa", `Herbaceous and Shrubby Vegetation` =
                     "Formação savânica/campestre", Farming = "Agropecuária (pasto, lavoura, silvicultura, mosaico)",
                   `Non vegetated area` = "Área não vegetada (urbano, mineração, solo exposto)",
                   Water = "Corpo d'água")[est$class_level_1]
est$pct <- 100 * est$area_ha / est$area_total_ha[1]
est <- est[, c("class_level_1", "classe_pt", "area_ha", "pct")]
names(est) <- c("`class_level_1`", "O que é (em saúde)", "Área (ha)", "% do RJ")

top_fl <- p20[p20$class_level_1 == "Forest", c("municipio", "area_ha", "area_total_ha",
                                               "pct_area_municipio", "auditoria")]
top_fl <- top_fl[order(-top_fl$pct_area_municipio), ][1:8, ]
names(top_fl) <- c("Município", "Floresta (ha)", "Área do município (ha)", "% floresta", "Auditoria")
aud <- table(p20$auditoria[!duplicated(p20$cod_municipio)])

area_rj <- unique(p20$area_total_ha)
txt <- sprintf(paste0(
  "Resultado (`calcular_percentual_municipal()`, malha do IBGE de 2020 via geobr, EPSG:5880):",
  "\n\n%s\n\n",
  "Somando os 92 municípios, as classes da Coleção 11 somam %s ha (≈ %s km²); a malha do IBGE soma %s ha (≈ %s km²), diferença de %s%%. A auditoria por município marca `divergente` quando a diferença passa de 2%%: aqui, %d municípios ficaram `ok` e %d `divergente` (na maioria litorâneos da Região dos Lagos e do Norte Fluminense, onde a máscara do MapBiomas e a linha de costa do IBGE divergem).",
  "\n\n**Municípios com maior percentual de floresta nativa em 2020:**\n\n%s"),
  tbl_md(est),
  fmt(sum(est$`Área (ha)`), 0), fmt(sum(est$`Área (ha)`) / 100, 0),
  fmt(sum(area_rj, na.rm = TRUE), 0), fmt(sum(area_rj, na.rm = TRUE) / 100, 0),
  fmt(100 * (sum(est$`Área (ha)`) - sum(area_rj, na.rm = TRUE)) / sum(area_rj, na.rm = TRUE)),
  aud[["ok"]], aud[["divergente"]], tbl_md(top_fl))
writeLines(txt, file.path(dir_saida, "rj2020.md"))

# 4. Multi-ano -------------------------------------------------------------
serie <- calcular_percentual_municipal(cobertura_rj_serie, uf = "RJ", nivel = 1)
s <- serie[serie$class_level_1 %in% c("Forest", "Farming", "Herbaceous and Shrubby Vegetation",
                                      "Water", "Non vegetated area"), ]
tot <- aggregate(cbind(area_ha) ~ ano + class_level_1, data = s, FUN = sum, na.rm = TRUE)
tot$area_total_ha <- aggregate(area_total_ha ~ ano, data = unique(s[, c("ano", "municipio", "area_total_ha")]),
                               FUN = sum)$area_total_ha[match(tot$ano, sort(unique(tot$ano)))]
tot$pct <- 100 * tot$area_ha / tot$area_total_ha
w <- reshape(tot[, c("ano", "class_level_1", "pct")], idvar = "ano", timevar = "class_level_1",
             direction = "wide")
names(w) <- sub("^pct\\.", "% ", names(w))
w <- w[, c("ano", "% Forest", "% Herbaceous and Shrubby Vegetation", "% Farming",
           "% Non vegetated area", "% Water")]
writeLines(c("Percentual do território do estado (soma dos 92 municípios), por ano:", "",
             tbl_md(w)),
           file.path(dir_saida, "multiano.md"))
cat("OK:", paste(list.files(dir_saida), collapse = ", "), "\n")
