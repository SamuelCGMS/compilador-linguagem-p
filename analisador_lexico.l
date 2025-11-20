%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef YACC_INTEGRATION
#include "analisador_sintatico.tab.h"
#else
// Definicao dos codigos dos tokens
#define TOKEN_INTEIRO 1
#define TOKEN_REAL 2
#define TOKEN_SE 3
#define TOKEN_ENTAO 4
#define TOKEN_SENAO 5
#define TOKEN_ENQUANTO 6
#define TOKEN_REPITA 7
#define TOKEN_ATE 8
#define TOKEN_LER 9
#define TOKEN_MOSTRAR 10
#define TOKEN_SOMA 11
#define TOKEN_SUBTRACAO 12
#define TOKEN_MULTIPLICACAO 13
#define TOKEN_DIVISAO 14
#define TOKEN_E 15
#define TOKEN_OU 16
#define TOKEN_MENOR_IGUAL 17
#define TOKEN_MAIOR_IGUAL 18
#define TOKEN_IGUAL 19
#define TOKEN_DIFERENTE 20
#define TOKEN_MENOR 21
#define TOKEN_MAIOR 22
#define TOKEN_ATRIBUICAO 23
#define TOKEN_PONTO_VIRGULA 24
#define TOKEN_VIRGULA 25
#define TOKEN_ABRE_PAREN 26
#define TOKEN_FECHA_PAREN 27
#define TOKEN_ABRE_CHAVE 28
#define TOKEN_FECHA_CHAVE 29
#define TOKEN_NUMERO_REAL 30
#define TOKEN_NUMERO_INTEIRO 31
#define TOKEN_IDENTIFICADOR 32
#define TOKEN_ERRO 33
#endif

int linha = 1;
char lexema[256];
char atributo[256];
%}

digito      [0-9]
letra       [a-zA-Z_]
numero      {digito}+
numero_real {numero}\.{numero}
identificador {letra}({letra}|{digito})*
espaco      [ \t]+

%%

"inteiro"       { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_INTEIRO; }
"real"          { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_REAL; }
"se"            { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_SE; }
"entao"         { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_ENTAO; }
"senao"         { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_SENAO; }
"enquanto"      { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_ENQUANTO; }
"repita"        { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_REPITA; }
"ate"           { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_ATE; }
"ler"           { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_LER; }
"mostrar"       { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_MOSTRAR; }

"+"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_SOMA; }
"-"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_SUBTRACAO; }
"*"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_MULTIPLICACAO; }
"/"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_DIVISAO; }

"&&"            { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_E; }
"||"            { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_OU; }

"<="            { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_MENOR_IGUAL; }
">="            { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_MAIOR_IGUAL; }
"=="            { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_IGUAL; }
"!="            { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_DIFERENTE; }
"<"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_MENOR; }
">"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_MAIOR; }

"="             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_ATRIBUICAO; }

";"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_PONTO_VIRGULA; }
","             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_VIRGULA; }
"("             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_ABRE_PAREN; }
")"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_FECHA_PAREN; }
"{"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_ABRE_CHAVE; }
"}"             { strcpy(lexema, yytext); strcpy(atributo, ""); return TOKEN_FECHA_CHAVE; }

{numero_real}   { strcpy(lexema, yytext); strcpy(atributo, yytext); 
                  #ifdef YACC_INTEGRATION
                  yylval.texto = strdup(yytext);
                  #endif
                  return TOKEN_NUMERO_REAL; }
{numero}        { strcpy(lexema, yytext); strcpy(atributo, yytext); 
                  #ifdef YACC_INTEGRATION
                  yylval.texto = strdup(yytext);
                  #endif
                  return TOKEN_NUMERO_INTEIRO; }
{identificador} { strcpy(lexema, yytext); strcpy(atributo, yytext); 
                  #ifdef YACC_INTEGRATION
                  yylval.texto = strdup(yytext);
                  #endif
                  return TOKEN_IDENTIFICADOR; }

"/*"            { 
                    int c;
                    while ((c = input()) != 0) {
                        if (c == '\n') linha++;
                        if (c == '*') {
                            if ((c = input()) == '/') break;
                            else unput(c);
                        }
                    }
                }

\n              { linha++; }
{espaco}        { /* Ignora espacos */ }
.               { strcpy(lexema, yytext); strcpy(atributo, "Caractere nao reconhecido"); return TOKEN_ERRO; }

%%

// Funcao que retorna o proximo token
int getToken() {
    return yylex();
}

#ifndef YACC_INTEGRATION
// Funcao para obter o nome do token a partir do codigo
const char* getNomeToken(int token) {
    switch(token) {
        case TOKEN_INTEIRO: return "INTEIRO";
        case TOKEN_REAL: return "REAL";
        case TOKEN_SE: return "SE";
        case TOKEN_ENTAO: return "ENTAO";
        case TOKEN_SENAO: return "SENAO";
        case TOKEN_ENQUANTO: return "ENQUANTO";
        case TOKEN_REPITA: return "REPITA";
        case TOKEN_ATE: return "ATE";
        case TOKEN_LER: return "LER";
        case TOKEN_MOSTRAR: return "MOSTRAR";
        case TOKEN_SOMA: return "SOMA";
        case TOKEN_SUBTRACAO: return "SUBTRACAO";
        case TOKEN_MULTIPLICACAO: return "MULTIPLICACAO";
        case TOKEN_DIVISAO: return "DIVISAO";
        case TOKEN_E: return "E";
        case TOKEN_OU: return "OU";
        case TOKEN_MENOR_IGUAL: return "MENOR_IGUAL";
        case TOKEN_MAIOR_IGUAL: return "MAIOR_IGUAL";
        case TOKEN_IGUAL: return "IGUAL";
        case TOKEN_DIFERENTE: return "DIFERENTE";
        case TOKEN_MENOR: return "MENOR";
        case TOKEN_MAIOR: return "MAIOR";
        case TOKEN_ATRIBUICAO: return "ATRIBUICAO";
        case TOKEN_PONTO_VIRGULA: return "PONTO_VIRGULA";
        case TOKEN_VIRGULA: return "VIRGULA";
        case TOKEN_ABRE_PAREN: return "ABRE_PAREN";
        case TOKEN_FECHA_PAREN: return "FECHA_PAREN";
        case TOKEN_ABRE_CHAVE: return "ABRE_CHAVE";
        case TOKEN_FECHA_CHAVE: return "FECHA_CHAVE";
        case TOKEN_NUMERO_REAL: return "NUMERO_REAL";
        case TOKEN_NUMERO_INTEIRO: return "NUMERO_INTEIRO";
        case TOKEN_IDENTIFICADOR: return "IDENTIFICADOR";
        case TOKEN_ERRO: return "ERRO";
        default: return "DESCONHECIDO";
    }
}

int main(int argc, char* argv[]) {
    FILE* arquivo;
    int token;
    
    printf("=================================================\n");
    printf("    ANALISADOR LEXICO PARA A LINGUAGEM P-\n");
    printf("=================================================\n\n");
    
    if (argc > 1) {
        arquivo = fopen(argv[1], "r");
        if (!arquivo) {
            printf("Erro: Nao foi possivel abrir o arquivo %s\n", argv[1]);
            return 1;
        }
        printf("Analisando arquivo: %s\n\n", argv[1]);
        yyin = arquivo;
    } else {
        arquivo = fopen("programa_teste.p", "r");
        if (!arquivo) {
            printf("Erro: Nao foi possivel abrir o arquivo programa_teste.p\n");
            return 1;
        }
        printf("Analisando arquivo: programa_teste.p\n\n");
        yyin = arquivo;
    }
    
    printf("%-7s %-20s %-15s %s\n", "LINHA", "TOKEN", "LEXEMA", "ATRIBUTO");
    printf("---------------------------------------------------------------\n");
    
    // Chama getToken() e recebe o codigo do token
    while ((token = getToken()) != 0) {
        // AGORA o main() recebe o token e imprime
        printf("%-7d %-20s %-15s", linha, getNomeToken(token), lexema);
        
        if (strlen(atributo) > 0) {
            printf(" %s", atributo);
        }
        printf("\n");
    }
    
    printf("---------------------------------------------------------------\n");
    printf("Analise concluida.\n");
    
    if (arquivo) {
        fclose(arquivo);
    }
    
    return 0;
}
#endif

int yywrap() {
    return 1;
}