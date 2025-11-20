# Compilador da linguagem P-

Projeto acadêmico em C que lê programas em P- e executa análise léxica, sintática e semântica. O analisador registra diagnósticos e pode exibir a árvore sintática.

## Como executar no Windows

No terminal MSYS2 UCRT64, com Flex, Bison e GCC disponíveis no PATH, execute na raiz do projeto.

```bash
bash compilar_ucrt64.sh
./analisador_semantico.exe programa_teste.p
./analisador_semantico.exe programa_teste.p --mostrar-arvore
```

O analisador grava o relatório em `analise_semantica.txt`. A opção `--mostrar-arvore` também exibe a árvore no terminal.

## Arquivos principais

- `analisador_lexico.l` define os tokens da linguagem.
- `analisador_sintatico.y` define a gramática, a árvore sintática e as regras semânticas.
- `programa_teste.p` traz exemplos de construções da linguagem.

Os arquivos originais de código têm última modificação em 20/11/2025. O README e a organização do repositório são posteriores.
