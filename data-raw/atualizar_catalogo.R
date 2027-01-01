# Auditoria do catálogo de URLs -------------------------------------------
#
# O MapBiomas republica as tabelas a cada coleção com um nome de arquivo
# que inclui ano/mês (ex.: sites/3/2026/10/...). Quando isso acontecer,
# 1) rode este script para ver quais URLs caíram;
# 2) confira https://brasil.mapbiomas.org/downloads/estatisticas/ e
#    https://brasil.mapbiomas.org/downloads/assets-no-google-earth-engine/;
# 3) atualize `url`, `colecao`, `ano_fim` e `layout` em R/catalogo.R;
# 4) rode os testes e atualize NEWS.md.
#
# Rode com o pacote carregado: devtools::load_all(); source("data-raw/atualizar_catalogo.R")

v <- verificar_fontes_solos()
print(v[, c("fonte_id", "status_http", "situacao")], n = 50)

caidas <- v[v$situacao %in% c("url_inexistente", "indisponivel"), , drop = FALSE]
if (nrow(caidas)) {
  message(nrow(caidas), " URL(s) precisam de atualiza\u00e7\u00e3o em R/catalogo.R")
}

# Exemplo de teste de um arquivo (lê a primeira aba e as colunas):
if (interactive()) {
  f <- catalogo_fontes()[catalogo_fontes()$id == "cobertura_30m", ]
  p <- obter_planilha(f, diretorio_cache_solos(), sobrescrever = TRUE)
  lida <- ler_planilha(p$planilha)
  str(lida$df[1:3, 1:15])
  print(padronizar_tabela(lida$df[1:100, ], f))
}
