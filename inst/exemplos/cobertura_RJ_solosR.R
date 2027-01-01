# ---------------------------------------------------------------------------
# O mesmo exemplo com o solosR: percentual de remanescente florestal e de
# vegetação nativa dos municípios do RJ em 2020.
# (equivalente a mapbiomas_datazoom_RJ.R, feito com datazoom.amazonia)
#
# Rode com:  Rscript inst/exemplos/cobertura_RJ_solosR.R
# ---------------------------------------------------------------------------

library(solosR)

# 1. Baixa a cobertura 30 m (Coleção 11) do RJ em 2020.
#    Na primeira vez baixa o arquivo oficial do MapBiomas e guarda no cache.
cobertura_rj_2020 <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)

# 2. Percentual do município, sem agrupar (uma linha por classe)
#    (ao contrário do load_mapbiomas(), o solosR já filtra a UF e o ano)
pct <- calcular_percentual_municipal(cobertura_rj_2020, uf = "RJ", ano = 2020)

# 3. Área total de cada município (uma linha por município)
total <- unique(pct[, c("cod_municipio", "municipio", "area_total_ha")])

# soma a área de um grupo de classes por município e calcula o %
soma_grupo <- function(linhas, nome_pct) {
  d <- aggregate(area_ha ~ cod_municipio, data = pct[linhas, ], FUN = sum, na.rm = TRUE)
  d <- merge(total, d, by = "cod_municipio")
  d[[nome_pct]] <- round(100 * d$area_ha / d$area_total_ha, 2)
  d
}

# Remanescente florestal: class_level_1 == "Forest" soma Formação Florestal,
# Formação Savânica, Mangue, Floresta Alagável, Savana Alagada, Restinga
# Arbórea e Restinga Herbácea/Arbustiva; a Silvicultura (eucalipto, pinus)
# fica em "Farming" e não entra.
remanescentes <- soma_grupo(pct$class_level_1 == "Forest", "pct_remanescente_florestal")

# Vegetação nativa total: floresta + formação natural não florestal
# ("Herbaceous and Shrubby Vegetation" na Coleção 11).
nativa <- soma_grupo(pct$class_level_1 %in% c("Forest", "Herbaceous and Shrubby Vegetation"),
                     "pct_vegetacao_nativa")

# 5. Tabela final (as duas métricas juntas, do maior para o menor)
tabela <- merge(
  remanescentes[, c("cod_municipio", "municipio", "area_ha", "area_total_ha",
                    "pct_remanescente_florestal")],
  nativa[, c("cod_municipio", "pct_vegetacao_nativa")],
  by = "cod_municipio")
names(tabela)[3] <- "area_remanescente_ha"
tabela <- tabela[order(-tabela$pct_remanescente_florestal), ]
row.names(tabela) <- NULL
print(head(tabela, 10), digits = 4)
