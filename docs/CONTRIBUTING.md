# Contribuindo com o solosR

Obrigado pelo interesse em contribuir. Este guia resume como abrir uma
issue, enviar uma correção e testar as alterações antes do *pull
request*.

## 1. Antes de abrir uma issue

- Rode `R.version.string`, `packageVersion("solosR")` e cole as duas
  saídas.
- Se o erro for de download, rode
  [`verificar_fontes_solos()`](https://wtassinari.github.io/solosR/reference/verificar_fontes_solos.md)
  e cole o resultado. As URLs das tabelas do MapBiomas mudam a cada
  coleção, e o erro costuma ser apenas uma URL antiga no `R/catalogo.R`.
- Se for erro no percentual, cole a saída de
  [`str()`](https://rdrr.io/r/utils/str.html) da tabela que você passou
  para
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md).

## 2. Fluxo de trabalho

1.  Faça um *fork* do repositório e clone localmente.
2.  Abra o `solosR.Rproj` no RStudio (ou Positron) e edite em `R/`.
3.  Documente com `roxygen2`: rode `devtools::document()` (ou
    [`roxygen2::roxygenise()`](https://roxygen2.r-lib.org/reference/roxygenize.html))
    para atualizar `man/` e `NAMESPACE`.
4.  Rode os testes: `devtools::test()`.
5.  Rode a checagem: `devtools::check()` e corrija erros e avisos.
6.  Atualize `NEWS.md` com uma linha em “solosR (versão de
    desenvolvimento)”.
7.  Envie o *pull request* explicando o problema e o que mudou.

## 3. Convenções do pacote

| Item              | Convenção                                                                                |
|:------------------|:-----------------------------------------------------------------------------------------|
| Nome das funções  | Português, verbo no infinitivo (`baixar_`, `calcular_`, `listar_`, `limpar_`)            |
| Parâmetros        | Português e no singular: `variavel`, `uf`, `cod_municipio`, `ano`, `periodo`, `arquivos` |
| Mensagens         | `erro()`, `aviso()` e `info()` de `R/condicoes.R` (baseados em `cli`/`rlang`)            |
| Condições de erro | Classe `solosR_<motivo>` (ex.: `solosR_download`, `solosR_variavel`)                     |
| Cache             | Sempre em `tools::R_user_dir("solosR", "cache")`                                         |
| Dados fixos       | Gerados por script em `data-raw/` (nunca editados à mão)                                 |
| Testes            | `testthat` 3ª edição; exemplos reais viram *fixtures* em `tests/testthat/fixtures/`      |

## 4. Adicionando ou atualizando uma variável

1.  Confira a URL atual em
    <https://brasil.mapbiomas.org/downloads/estatisticas/>.
2.  Edite a entrada da variável em `R/catalogo.R` (campos `url`, `anos`,
    `aba`, `status`).
3.  Se o layout da aba mudou, ajuste `ler_planilha()` em
    `R/ler_tabelas.R`.
4.  Salve um recorte pequeno (um município, dois anos) em
    `tests/testthat/fixtures/` e escreva um teste em
    `tests/testthat/test-schema.R`.
5.  Rode `Rscript data-raw/gerar_readme.R` para atualizar as tabelas do
    README.

## 5. Estilo de código

- Use o *pipe* nativo do R (`|>`) e evite dependências novas sem
  necessidade.
- Nomes de objetos em `snake_case` e em português para variáveis que o
  usuário vê.
- Um arquivo em `R/` por assunto; funções internas não exportadas.
- Prefira
  [`cli::cli_abort()`](https://cli.r-lib.org/reference/cli_abort.html)
  com a mensagem orientando a solução.
