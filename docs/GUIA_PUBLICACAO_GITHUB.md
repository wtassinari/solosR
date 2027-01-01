# Como publicar o solosR no GitHub (passo a passo)

Este guia leva o pacote do computador local até
`remotes::install_github("wtassinari/solosR")` funcionando, com site de
documentação e checagem automática.

## 1. Criar o repositório

1.  No GitHub, clique em **New repository**.
2.  Nome: `solosR`. Descrição sugerida: *“Extração e cálculo de
    percentuais municipais de uso e cobertura da terra do MapBiomas
    (R)”*.
3.  Público, **sem** README, `.gitignore` ou licença (já existem no
    pacote).
4.  Copie a URL, por exemplo `https://github.com/wtassinari/solosR.git`.

## 2. Enviar o código (primeira vez)

No RStudio ou Positron, com o projeto `solosR.Rproj` aberto, no painel
**Terminal**:

``` bash
git init
git add .
git commit -m "Primeira versão do solosR 0.1.0"
git branch -M main
git remote add origin https://github.com/wtassinari/solosR.git
git push -u origin main
```

Ou rode `usethis::use_github()` (precisa de `usethis` e `gh`
configurados).

## 3. Conferir a instalação direto do GitHub

``` r
remotes::install_github("wtassinari/solosR")
library(solosR)
baixar_solos(variavel = "cobertura_30m", uf = "RR", ano = 2020)
```

Isso funciona porque o repositório é um pacote R completo
(`DESCRIPTION`, `NAMESPACE`, `R/`, `man/`). Nada mais é necessário.

## 4. Ativar o site de documentação (pkgdown)

A pasta `docs/` já foi gerada e está no repositório. Para publicar:

1.  **Settings → Pages**.
2.  Em *Source*, escolha **Deploy from a branch**.
3.  *Branch*: `main`; *Folder*: `/docs`. Clique em **Save**.
4.  Em alguns minutos o site fica em
    <https://wtassinari.github.io/solosR/>.

Depois de qualquer mudança nas funções ou no README, atualize o site
local:

``` r
pkgdown::build_site()   # regenera docs/
```

e faça commit da pasta `docs/`. Alternativa: deixar o workflow
`.github/workflows/pkgdown.yaml` reconstruir o site a cada `push` (nesse
caso, ele mesmo faz o commit de `docs/`).

## 5. Checagem automática (GitHub Actions)

O workflow `.github/workflows/R-CMD-check.yaml` roda o `R CMD check` no
Linux, macOS e Windows a cada `push` e *pull request*. Na primeira
execução:

1.  Aba **Actions** do repositório.
2.  Abra o run que falhou (se houver) e veja qual plataforma acusou
    problema.
3.  O selo no README já aponta para esse workflow.

Se o job reclamar de `datazoom.amazonia`, é esperado: o pacote está só
em `Suggests` e o workflow usa `_R_CHECK_FORCE_SUGGESTS_: false`.

## 6. Primeira versão (tag e release)

``` bash
git tag -a v0.1.0 -m "solosR 0.1.0"
git push origin v0.1.0
```

No GitHub: **Releases → Draft a new release**, escolha a tag `v0.1.0`,
cole o conteúdo do `NEWS.md` e publique. A partir daí dá para instalar a
versão fixa com `remotes::install_github("wtassinari/solosR@v0.1.0")`.

Opcional: rode `R CMD build .` e anexe o `solosR_0.1.0.tar.gz` à
release.

## 7. Zenodo (DOI), se quiser citar o pacote em artigo

1.  Entre em <https://zenodo.org> com a conta do GitHub.
2.  **Settings → GitHub**, ative o repositório `wtassinari/solosR`.
3.  Publique uma nova release; o Zenodo gera um DOI.
4.  Cole o DOI em `CITATION.cff` e no README.

## 8. Checklist final

- `devtools::check()` sem erros nem avisos (NOTEs aceitáveis: UTF-8 e
  `datazoom.amazonia`).
- Sticker visível no README (`man/figures/logo.png`).
- Página **Settings → Pages** publicada.
- Aba **Actions** verde.
- `remotes::install_github("wtassinari/solosR")` em um computador limpo.
- Release `v0.1.0` criada.
