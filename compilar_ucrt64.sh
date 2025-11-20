#!/bin/bash
# Script de compilacao para UCRT64 - Analisador Semantico P-

echo "==================================================="
echo "  COMPILACAO DO ANALISADOR SEMANTICO PARA P-"
echo "==================================================="
echo ""

# Verifica se estamos no diretorio correto
if [ ! -f "analisador_sintatico.y" ]; then
    echo "ERRO: arquivo analisador_sintatico.y nao encontrado!"
    echo "Execute este script no diretorio do trabalho."
    exit 1
fi

echo "[1/4] Gerando analisador sintatico com Bison..."
bison -d analisador_sintatico.y
if [ $? -ne 0 ]; then
    echo "ERRO ao executar bison!"
    exit 1
fi

echo "[2/4] Gerando analisador lexico com Flex..."
flex analisador_lexico.l
if [ $? -ne 0 ]; then
    echo "ERRO ao executar flex!"
    exit 1
fi

echo "[3/4] Compilando com GCC..."
gcc -DYACC_INTEGRATION -g -Wall -o analisador_semantico.exe analisador_sintatico.tab.c lex.yy.c
if [ $? -ne 0 ]; then
    echo "ERRO ao compilar!"
    exit 1
fi

echo "[4/4] Limpando arquivos temporarios..."
rm -f analisador_sintatico.tab.c analisador_sintatico.tab.h lex.yy.c

echo ""
echo "==================================================="
echo "  COMPILACAO CONCLUIDA COM SUCESSO!"
echo "==================================================="
echo ""
echo "Executavel gerado: analisador_semantico.exe"
echo ""
echo "Para executar:"
echo "  ./analisador_semantico.exe programa_teste.p"
echo ""
echo "Para ver a arvore na tela:"
echo "  ./analisador_semantico.exe programa_teste.p --mostrar-arvore"
echo ""
