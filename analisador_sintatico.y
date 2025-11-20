%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// ============================================================================
// ESTRUTURAS PARA A ARVORE SINTATICA ABSTRATA (AST)
// ============================================================================

// Tipos de nodos da AST
typedef enum {
    // Programa e declaracoes
    NO_PROGRAMA,
    NO_LISTA_DECLARACOES,
    NO_DECLARACAO,
    NO_LISTA_IDENTIFICADORES,
    
    // Tipos
    NO_TIPO_INTEIRO,
    NO_TIPO_REAL,
    
    // Comandos
    NO_BLOCO,
    NO_LISTA_COMANDOS,
    NO_ATRIBUICAO,
    NO_LER,
    NO_MOSTRAR,
    NO_SE,
    NO_SE_SENAO,
    NO_ENQUANTO,
    NO_REPITA,
    
    // Expressoes
    NO_OPERADOR_LOGICO,
    NO_OPERADOR_RELACIONAL,
    NO_OPERADOR_ARITMETICO,
    NO_IDENTIFICADOR,
    NO_NUMERO_INTEIRO,
    NO_NUMERO_REAL,
    
    // Conversao de tipo (para ajuste da AST)
    NO_CONVERSAO_INT_PARA_REAL
} TipoNo;

// ============================================================================
// SISTEMA DE TIPOS PARA ANALISE SEMANTICA
// ============================================================================

typedef enum {
    TIPO_DESCONHECIDO,
    TIPO_INTEIRO,
    TIPO_REAL,
    TIPO_BOOLEANO,
    TIPO_ERRO
} TipoDado;

// Forward declaration
struct No;

// Estrutura de um nodo da AST
typedef struct No {
    TipoNo tipo;
    char* valor;           // Para identificadores, numeros, operadores
    struct No** filhos;    // Array de ponteiros para filhos
    int num_filhos;        // Numero de filhos
    int capacidade;        // Capacidade alocada
    TipoDado tipo_dado;    // Tipo semantico (para analise semantica)
    int linha;             // Linha do codigo fonte (para mensagens de erro)
} No;

// ============================================================================
// TABELA DE SIMBOLOS
// ============================================================================

typedef struct {
    char* nome;
    TipoDado tipo;
    int endereco;          // Endereco de memoria (em bytes)
    int linha_declaracao;  // Linha onde foi declarada
} Simbolo;

typedef struct {
    Simbolo* simbolos;
    int tamanho;
    int capacidade;
    int proximo_endereco;  // Proximo endereco de memoria disponivel
} TabelaSimbolos;

TabelaSimbolos* tabela_simbolos = NULL;

// Variaveis globais
No* raiz_ast = NULL;
No* ast_original = NULL;  // Copia da AST antes do ajuste semantico
int erros_sintaticos = 0;
int erros_semanticos = 0;
int mostrar_arvore = 0;  // Flag para mostrar a arvore (pode ser ativada por argumento)

// Declaracoes externas
extern int yylex();
extern int linha;
extern char* yytext;
extern FILE* yyin;

// Prototipos de funcoes - AST
void yyerror(const char* s);
No* criar_no(TipoNo tipo, char* valor);
void adicionar_filho(No* pai, No* filho);
void liberar_ast(No* no);
void imprimir_ast(No* no, int nivel);
void imprimir_ast_arquivo(FILE* arquivo, No* no, int nivel);
No* copiar_ast(No* no);
const char* tipo_no_para_string(TipoNo tipo);

// Prototipos de funcoes - Tabela de simbolos
TabelaSimbolos* criar_tabela_simbolos();
void inserir_simbolo(TabelaSimbolos* tabela, const char* nome, TipoDado tipo, int linha_decl);
Simbolo* buscar_simbolo(TabelaSimbolos* tabela, const char* nome);
void liberar_tabela_simbolos(TabelaSimbolos* tabela);
void imprimir_tabela_simbolos(TabelaSimbolos* tabela);
void imprimir_tabela_simbolos_arquivo(FILE* arquivo, TabelaSimbolos* tabela);

// Prototipos de funcoes - Analise semantica
void erro_semantico(const char* mensagem, int linha);
TipoDado analisar_semantica(No* no);
void processar_declaracoes(No* no);
TipoDado obter_tipo_expressao(No* no);
No* ajustar_tipo(No* no, TipoDado tipo_esperado);
No* criar_no_conversao(No* filho);

// ============================================================================
// FUNCOES PARA MANIPULACAO DA AST
// ============================================================================

// Cria um novo nodo da AST
No* criar_no(TipoNo tipo, char* valor) {
    No* no = (No*)malloc(sizeof(No));
    if (!no) {
        fprintf(stderr, "Erro: falha ao alocar memoria para nodo da AST\n");
        exit(1);
    }
    
    no->tipo = tipo;
    no->valor = valor ? strdup(valor) : NULL;
    no->filhos = NULL;
    no->num_filhos = 0;
    no->capacidade = 0;
    no->tipo_dado = TIPO_DESCONHECIDO;
    no->linha = linha;
    
    return no;
}

// Adiciona um filho a um nodo
void adicionar_filho(No* pai, No* filho) {
    if (!pai || !filho) return;
    
    // Expandir array se necessario
    if (pai->num_filhos >= pai->capacidade) {
        pai->capacidade = pai->capacidade == 0 ? 4 : pai->capacidade * 2;
        pai->filhos = (No**)realloc(pai->filhos, pai->capacidade * sizeof(No*));
        if (!pai->filhos) {
            fprintf(stderr, "Erro: falha ao alocar memoria para filhos\n");
            exit(1);
        }
    }
    
    pai->filhos[pai->num_filhos++] = filho;
}

// Libera a memoria da AST
void liberar_ast(No* no) {
    if (!no) return;
    
    for (int i = 0; i < no->num_filhos; i++) {
        liberar_ast(no->filhos[i]);
    }
    
    if (no->valor) free(no->valor);
    if (no->filhos) free(no->filhos);
    free(no);
}

// Copia a AST (para guardar versao original antes de ajustes)
No* copiar_ast(No* no) {
    if (!no) return NULL;
    
    No* copia = (No*)malloc(sizeof(No));
    if (!copia) {
        fprintf(stderr, "Erro: falha ao alocar memoria para copia da AST\n");
        exit(1);
    }
    
    copia->tipo = no->tipo;
    copia->valor = no->valor ? strdup(no->valor) : NULL;
    copia->tipo_dado = no->tipo_dado;
    copia->linha = no->linha;
    copia->num_filhos = no->num_filhos;
    copia->capacidade = no->num_filhos;
    
    if (no->num_filhos > 0) {
        copia->filhos = (No**)malloc(copia->capacidade * sizeof(No*));
        if (!copia->filhos) {
            fprintf(stderr, "Erro: falha ao alocar memoria para filhos da copia\n");
            exit(1);
        }
        for (int i = 0; i < no->num_filhos; i++) {
            copia->filhos[i] = copiar_ast(no->filhos[i]);
        }
    } else {
        copia->filhos = NULL;
    }
    
    return copia;
}

// Converte tipo de nodo para string (para impressao)
const char* tipo_no_para_string(TipoNo tipo) {
    switch(tipo) {
        case NO_PROGRAMA: return "PROGRAMA";
        case NO_LISTA_DECLARACOES: return "LISTA_DECLARACOES";
        case NO_DECLARACAO: return "DECLARACAO";
        case NO_LISTA_IDENTIFICADORES: return "LISTA_IDENTIFICADORES";
        case NO_TIPO_INTEIRO: return "TIPO_INTEIRO";
        case NO_TIPO_REAL: return "TIPO_REAL";
        case NO_BLOCO: return "BLOCO";
        case NO_LISTA_COMANDOS: return "LISTA_COMANDOS";
        case NO_ATRIBUICAO: return "ATRIBUICAO";
        case NO_LER: return "LER";
        case NO_MOSTRAR: return "MOSTRAR";
        case NO_SE: return "SE";
        case NO_SE_SENAO: return "SE_SENAO";
        case NO_ENQUANTO: return "ENQUANTO";
        case NO_REPITA: return "REPITA";
        case NO_OPERADOR_LOGICO: return "OP_LOGICO";
        case NO_OPERADOR_RELACIONAL: return "OP_RELACIONAL";
        case NO_OPERADOR_ARITMETICO: return "OP_ARITMETICO";
        case NO_IDENTIFICADOR: return "IDENTIFICADOR";
        case NO_NUMERO_INTEIRO: return "NUMERO_INTEIRO";
        case NO_NUMERO_REAL: return "NUMERO_REAL";
        case NO_CONVERSAO_INT_PARA_REAL: return "CONVERSAO_INT_PARA_REAL";
        default: return "DESCONHECIDO";
    }
}

// Converte TipoDado para string
const char* tipo_dado_para_string(TipoDado tipo) {
    switch(tipo) {
        case TIPO_INTEIRO: return "inteiro";
        case TIPO_REAL: return "real";
        case TIPO_BOOLEANO: return "booleano";
        case TIPO_ERRO: return "erro";
        case TIPO_DESCONHECIDO: return "desconhecido";
        default: return "invalido";
    }
}

// Imprime a AST de forma hierarquica
void imprimir_ast(No* no, int nivel) {
    if (!no) return;
    
    // Indentacao
    for (int i = 0; i < nivel; i++) {
        printf("  ");
    }
    
    // Imprime o nodo
    printf("- %s", tipo_no_para_string(no->tipo));
    if (no->valor) {
        printf(": %s", no->valor);
    }
    if (no->tipo_dado != TIPO_DESCONHECIDO) {
        printf(" [tipo: %s]", tipo_dado_para_string(no->tipo_dado));
    }
    printf("\n");
    
    // Imprime os filhos
    for (int i = 0; i < no->num_filhos; i++) {
        imprimir_ast(no->filhos[i], nivel + 1);
    }
}

// Imprime a AST em arquivo
void imprimir_ast_arquivo(FILE* arquivo, No* no, int nivel) {
    if (!no) return;
    
    // Indentacao
    for (int i = 0; i < nivel; i++) {
        fprintf(arquivo, "  ");
    }
    
    // Imprime o nodo
    fprintf(arquivo, "- %s", tipo_no_para_string(no->tipo));
    if (no->valor) {
        fprintf(arquivo, ": %s", no->valor);
    }
    if (no->tipo_dado != TIPO_DESCONHECIDO) {
        fprintf(arquivo, " [tipo: %s]", tipo_dado_para_string(no->tipo_dado));
    }
    fprintf(arquivo, "\n");
    
    // Imprime os filhos
    for (int i = 0; i < no->num_filhos; i++) {
        imprimir_ast_arquivo(arquivo, no->filhos[i], nivel + 1);
    }
}

// ============================================================================
// FUNCOES DA TABELA DE SIMBOLOS
// ============================================================================

TabelaSimbolos* criar_tabela_simbolos() {
    TabelaSimbolos* tabela = (TabelaSimbolos*)malloc(sizeof(TabelaSimbolos));
    if (!tabela) {
        fprintf(stderr, "Erro: falha ao alocar memoria para tabela de simbolos\n");
        exit(1);
    }
    
    tabela->capacidade = 16;
    tabela->tamanho = 0;
    tabela->proximo_endereco = 0;
    tabela->simbolos = (Simbolo*)malloc(tabela->capacidade * sizeof(Simbolo));
    
    if (!tabela->simbolos) {
        fprintf(stderr, "Erro: falha ao alocar memoria para simbolos\n");
        exit(1);
    }
    
    return tabela;
}

void inserir_simbolo(TabelaSimbolos* tabela, const char* nome, TipoDado tipo, int linha_decl) {
    // Verifica se ja existe
    Simbolo* existente = buscar_simbolo(tabela, nome);
    if (existente) {
        erro_semantico("Variavel ja declarada", linha_decl);
        return;
    }
    
    // Expande tabela se necessario
    if (tabela->tamanho >= tabela->capacidade) {
        tabela->capacidade *= 2;
        tabela->simbolos = (Simbolo*)realloc(tabela->simbolos, 
                                             tabela->capacidade * sizeof(Simbolo));
        if (!tabela->simbolos) {
            fprintf(stderr, "Erro: falha ao realocar memoria para simbolos\n");
            exit(1);
        }
    }
    
    // Insere novo simbolo
    Simbolo* novo = &tabela->simbolos[tabela->tamanho++];
    novo->nome = strdup(nome);
    novo->tipo = tipo;
    novo->endereco = tabela->proximo_endereco;
    novo->linha_declaracao = linha_decl;
    
    // Atualiza proximo endereco (inteiro = 4 bytes, real = 8 bytes)
    if (tipo == TIPO_INTEIRO) {
        tabela->proximo_endereco += 4;
    } else if (tipo == TIPO_REAL) {
        tabela->proximo_endereco += 8;
    }
}

Simbolo* buscar_simbolo(TabelaSimbolos* tabela, const char* nome) {
    for (int i = 0; i < tabela->tamanho; i++) {
        if (strcmp(tabela->simbolos[i].nome, nome) == 0) {
            return &tabela->simbolos[i];
        }
    }
    return NULL;
}

void liberar_tabela_simbolos(TabelaSimbolos* tabela) {
    if (!tabela) return;
    
    for (int i = 0; i < tabela->tamanho; i++) {
        free(tabela->simbolos[i].nome);
    }
    free(tabela->simbolos);
    free(tabela);
}

void imprimir_tabela_simbolos(TabelaSimbolos* tabela) {
    printf("\n=================================================\n");
    printf("            TABELA DE SIMBOLOS\n");
    printf("=================================================\n\n");
    printf("%-20s %-12s %-15s %-10s\n", "NOME", "TIPO", "ENDERECO", "LINHA");
    printf("---------------------------------------------------------------\n");
    
    for (int i = 0; i < tabela->tamanho; i++) {
        Simbolo* s = &tabela->simbolos[i];
        printf("%-20s %-12s %-15d %-10d\n", 
               s->nome, 
               tipo_dado_para_string(s->tipo),
               s->endereco,
               s->linha_declaracao);
    }
    
    printf("---------------------------------------------------------------\n");
    printf("Total de variaveis: %d\n", tabela->tamanho);
    printf("Total de memoria utilizada: %d bytes\n", tabela->proximo_endereco);
}

void imprimir_tabela_simbolos_arquivo(FILE* arquivo, TabelaSimbolos* tabela) {
    fprintf(arquivo, "\n=================================================\n");
    fprintf(arquivo, "            TABELA DE SIMBOLOS\n");
    fprintf(arquivo, "=================================================\n\n");
    fprintf(arquivo, "%-20s %-12s %-15s %-10s\n", "NOME", "TIPO", "ENDERECO", "LINHA");
    fprintf(arquivo, "---------------------------------------------------------------\n");
    
    for (int i = 0; i < tabela->tamanho; i++) {
        Simbolo* s = &tabela->simbolos[i];
        fprintf(arquivo, "%-20s %-12s %-15d %-10d\n", 
               s->nome, 
               tipo_dado_para_string(s->tipo),
               s->endereco,
               s->linha_declaracao);
    }
    
    fprintf(arquivo, "---------------------------------------------------------------\n");
    fprintf(arquivo, "Total de variaveis: %d\n", tabela->tamanho);
    fprintf(arquivo, "Total de memoria utilizada: %d bytes\n", tabela->proximo_endereco);
}

// ============================================================================
// FUNCOES DE ANALISE SEMANTICA
// ============================================================================

void erro_semantico(const char* mensagem, int linha) {
    erros_semanticos++;
    printf("\n*** ERRO SEMANTICO na linha %d: %s ***\n", linha, mensagem);
}

// Processa declaracoes e preenche tabela de simbolos
void processar_declaracoes(No* no) {
    if (!no) return;
    
    if (no->tipo == NO_DECLARACAO) {
        // Primeiro filho: tipo
        // Segundo filho: lista de identificadores
        if (no->num_filhos != 2) return;
        
        No* no_tipo = no->filhos[0];
        No* lista_ids = no->filhos[1];
        
        TipoDado tipo = (no_tipo->tipo == NO_TIPO_INTEIRO) ? TIPO_INTEIRO : TIPO_REAL;
        
        // Percorre lista de identificadores
        for (int i = 0; i < lista_ids->num_filhos; i++) {
            No* id = lista_ids->filhos[i];
            if (id->tipo == NO_IDENTIFICADOR && id->valor) {
                inserir_simbolo(tabela_simbolos, id->valor, tipo, id->linha);
            }
        }
    }
    
    // Recursivamente processa filhos
    for (int i = 0; i < no->num_filhos; i++) {
        processar_declaracoes(no->filhos[i]);
    }
}

// Cria nodo de conversao int->real
No* criar_no_conversao(No* filho) {
    No* conversao = criar_no(NO_CONVERSAO_INT_PARA_REAL, "int_para_real");
    conversao->tipo_dado = TIPO_REAL;
    adicionar_filho(conversao, filho);
    return conversao;
}

// Ajusta tipo da expressao
No* ajustar_tipo(No* no, TipoDado tipo_esperado) {
    if (!no) return no;
    
    TipoDado tipo_atual = no->tipo_dado;
    
    // Se tipo atual e inteiro e esperado e real, converte
    if (tipo_atual == TIPO_INTEIRO && tipo_esperado == TIPO_REAL) {
        return criar_no_conversao(no);
    }
    
    return no;
}

// Obtem tipo de uma expressao
TipoDado obter_tipo_expressao(No* no) {
    if (!no) return TIPO_ERRO;
    
    switch (no->tipo) {
        case NO_NUMERO_INTEIRO:
            no->tipo_dado = TIPO_INTEIRO;
            return TIPO_INTEIRO;
            
        case NO_NUMERO_REAL:
            no->tipo_dado = TIPO_REAL;
            return TIPO_REAL;
            
        case NO_IDENTIFICADOR: {
            Simbolo* simbolo = buscar_simbolo(tabela_simbolos, no->valor);
            if (!simbolo) {
                erro_semantico("Variavel nao declarada", no->linha);
                no->tipo_dado = TIPO_ERRO;
                return TIPO_ERRO;
            }
            no->tipo_dado = simbolo->tipo;
            return simbolo->tipo;
        }
        
        case NO_OPERADOR_LOGICO: {
            // && e || requerem operandos booleanos e retornam booleano
            TipoDado tipo_esq = obter_tipo_expressao(no->filhos[0]);
            TipoDado tipo_dir = obter_tipo_expressao(no->filhos[1]);
            
            if (tipo_esq != TIPO_BOOLEANO) {
                erro_semantico("Operador logico requer operando booleano a esquerda", no->linha);
            }
            if (tipo_dir != TIPO_BOOLEANO) {
                erro_semantico("Operador logico requer operando booleano a direita", no->linha);
            }
            
            no->tipo_dado = TIPO_BOOLEANO;
            return TIPO_BOOLEANO;
        }
        
        case NO_OPERADOR_RELACIONAL: {
            // Operadores relacionais requerem int ou real e retornam booleano
            TipoDado tipo_esq = obter_tipo_expressao(no->filhos[0]);
            TipoDado tipo_dir = obter_tipo_expressao(no->filhos[1]);
            
            if (tipo_esq != TIPO_INTEIRO && tipo_esq != TIPO_REAL) {
                erro_semantico("Operador relacional requer operando inteiro ou real", no->linha);
            }
            if (tipo_dir != TIPO_INTEIRO && tipo_dir != TIPO_REAL) {
                erro_semantico("Operador relacional requer operando inteiro ou real", no->linha);
            }
            
            // Ajusta tipos se necessario
            if (tipo_esq == TIPO_INTEIRO && tipo_dir == TIPO_REAL) {
                no->filhos[0] = ajustar_tipo(no->filhos[0], TIPO_REAL);
            } else if (tipo_esq == TIPO_REAL && tipo_dir == TIPO_INTEIRO) {
                no->filhos[1] = ajustar_tipo(no->filhos[1], TIPO_REAL);
            }
            
            no->tipo_dado = TIPO_BOOLEANO;
            return TIPO_BOOLEANO;
        }
        
        case NO_OPERADOR_ARITMETICO: {
            // Operadores aritmeticos requerem int ou real
            TipoDado tipo_esq = obter_tipo_expressao(no->filhos[0]);
            TipoDado tipo_dir = obter_tipo_expressao(no->filhos[1]);
            
            if (tipo_esq != TIPO_INTEIRO && tipo_esq != TIPO_REAL) {
                erro_semantico("Operador aritmetico requer operando inteiro ou real", no->linha);
                no->tipo_dado = TIPO_ERRO;
                return TIPO_ERRO;
            }
            if (tipo_dir != TIPO_INTEIRO && tipo_dir != TIPO_REAL) {
                erro_semantico("Operador aritmetico requer operando inteiro ou real", no->linha);
                no->tipo_dado = TIPO_ERRO;
                return TIPO_ERRO;
            }
            
            // Se ambos inteiros, retorna inteiro; caso contrario, retorna real
            if (tipo_esq == TIPO_INTEIRO && tipo_dir == TIPO_INTEIRO) {
                no->tipo_dado = TIPO_INTEIRO;
                return TIPO_INTEIRO;
            } else {
                // Ajusta tipos para real
                if (tipo_esq == TIPO_INTEIRO) {
                    no->filhos[0] = ajustar_tipo(no->filhos[0], TIPO_REAL);
                }
                if (tipo_dir == TIPO_INTEIRO) {
                    no->filhos[1] = ajustar_tipo(no->filhos[1], TIPO_REAL);
                }
                no->tipo_dado = TIPO_REAL;
                return TIPO_REAL;
            }
        }
        
        case NO_CONVERSAO_INT_PARA_REAL:
            no->tipo_dado = TIPO_REAL;
            return TIPO_REAL;
        
        default:
            return TIPO_DESCONHECIDO;
    }
}

// Analise semantica principal
TipoDado analisar_semantica(No* no) {
    if (!no) return TIPO_DESCONHECIDO;
    
    switch (no->tipo) {
        case NO_PROGRAMA:
            // Processa declaracoes primeiro
            if (no->num_filhos >= 1) {
                processar_declaracoes(no->filhos[0]);
            }
            // Depois analisa o bloco
            for (int i = 0; i < no->num_filhos; i++) {
                analisar_semantica(no->filhos[i]);
            }
            break;
            
        case NO_ATRIBUICAO: {
            // Primeiro filho: identificador, segundo: expressao
            No* id = no->filhos[0];
            No* expr = no->filhos[1];
            
            Simbolo* simbolo = buscar_simbolo(tabela_simbolos, id->valor);
            if (!simbolo) {
                erro_semantico("Variavel nao declarada", id->linha);
                break;
            }
            
            TipoDado tipo_expr = obter_tipo_expressao(expr);
            
            // Ajusta tipo da expressao para o tipo da variavel
            if (tipo_expr == TIPO_INTEIRO && simbolo->tipo == TIPO_REAL) {
                no->filhos[1] = ajustar_tipo(expr, TIPO_REAL);
            } else if (tipo_expr == TIPO_REAL && simbolo->tipo == TIPO_INTEIRO) {
                erro_semantico("Nao e possivel atribuir real a variavel inteira", no->linha);
            } else if (tipo_expr == TIPO_BOOLEANO) {
                erro_semantico("Nao e possivel atribuir booleano a variavel numerica", no->linha);
            }
            break;
        }
        
        case NO_LER: {
            // Verifica se variavel foi declarada
            No* id = no->filhos[0];
            Simbolo* simbolo = buscar_simbolo(tabela_simbolos, id->valor);
            if (!simbolo) {
                erro_semantico("Variavel nao declarada", id->linha);
            } else if (simbolo->tipo != TIPO_INTEIRO && simbolo->tipo != TIPO_REAL) {
                erro_semantico("Comando ler requer variavel inteira ou real", no->linha);
            }
            break;
        }
        
        case NO_MOSTRAR: {
            // Verifica se expressao e valida (apenas inteira ou real)
            TipoDado tipo = obter_tipo_expressao(no->filhos[0]);
            if (tipo != TIPO_INTEIRO && tipo != TIPO_REAL) {
                erro_semantico("Comando mostrar requer expressao inteira ou real", no->linha);
            }
            break;
        }
        
        case NO_SE:
        case NO_SE_SENAO: {
            // Expressao de controle deve ser booleana
            TipoDado tipo_cond = obter_tipo_expressao(no->filhos[0]);
            if (tipo_cond != TIPO_BOOLEANO) {
                erro_semantico("Condicao do comando 'se' deve ser booleana", no->linha);
            }
            // Analisa comandos
            for (int i = 1; i < no->num_filhos; i++) {
                analisar_semantica(no->filhos[i]);
            }
            break;
        }
        
        case NO_ENQUANTO: {
            // Expressao de controle deve ser booleana
            TipoDado tipo_cond = obter_tipo_expressao(no->filhos[0]);
            if (tipo_cond != TIPO_BOOLEANO) {
                erro_semantico("Condicao do comando 'enquanto' deve ser booleana", no->linha);
            }
            analisar_semantica(no->filhos[1]);
            break;
        }
        
        case NO_REPITA: {
            // Comando primeiro, condicao depois
            analisar_semantica(no->filhos[0]);
            TipoDado tipo_cond = obter_tipo_expressao(no->filhos[1]);
            if (tipo_cond != TIPO_BOOLEANO) {
                erro_semantico("Condicao do comando 'repita' deve ser booleana", no->linha);
            }
            break;
        }
        
        default:
            // Recursivamente analisa filhos
            for (int i = 0; i < no->num_filhos; i++) {
                analisar_semantica(no->filhos[i]);
            }
            break;
    }
    
    return TIPO_DESCONHECIDO;
}

%}

/* Tipos dos simbolos nao-terminais - DEVE vir ANTES dos tokens */
%union {
    struct No* no;
    char* texto;
}

/* Definicao dos tokens */
%token TOKEN_INTEIRO TOKEN_REAL TOKEN_SE TOKEN_ENTAO TOKEN_SENAO
%token TOKEN_ENQUANTO TOKEN_REPITA TOKEN_ATE TOKEN_LER TOKEN_MOSTRAR
%token TOKEN_SOMA TOKEN_SUBTRACAO TOKEN_MULTIPLICACAO TOKEN_DIVISAO
%token TOKEN_E TOKEN_OU
%token TOKEN_MENOR_IGUAL TOKEN_MAIOR_IGUAL TOKEN_IGUAL TOKEN_DIFERENTE
%token TOKEN_MENOR TOKEN_MAIOR
%token TOKEN_ATRIBUICAO
%token TOKEN_PONTO_VIRGULA TOKEN_VIRGULA
%token TOKEN_ABRE_PAREN TOKEN_FECHA_PAREN
%token TOKEN_ABRE_CHAVE TOKEN_FECHA_CHAVE
%token TOKEN_NUMERO_REAL TOKEN_NUMERO_INTEIRO TOKEN_IDENTIFICADOR
%token TOKEN_ERRO

%type <no> programa declaracoes declaracao tipo lista_identificadores
%type <no> bloco comandos comando atribuicao entrada saida
%type <no> selecao repeticao_enquanto repeticao_repita
%type <no> expressao expressao_logica expressao_relacional 
%type <no> expressao_aritmetica termo fator

%type <texto> TOKEN_IDENTIFICADOR TOKEN_NUMERO_INTEIRO TOKEN_NUMERO_REAL

/* Precedencia e associatividade (CORRIGIDA conforme PDF) */
%left TOKEN_OU
%left TOKEN_E
%left TOKEN_MENOR TOKEN_MENOR_IGUAL TOKEN_MAIOR TOKEN_MAIOR_IGUAL TOKEN_IGUAL TOKEN_DIFERENTE
%left TOKEN_SOMA TOKEN_SUBTRACAO
%left TOKEN_MULTIPLICACAO TOKEN_DIVISAO

%%

/* ============================================================================
   REGRAS DA GRAMATICA DA LINGUAGEM P-
   ============================================================================ */

/* Programa principal: declaracoes + bloco */
programa:
    declaracoes bloco
    { 
        $$ = criar_no(NO_PROGRAMA, NULL);
        adicionar_filho($$, $1);
        adicionar_filho($$, $2);
        raiz_ast = $$;  // Armazena a raiz da AST
    }
    ;

/* Declaracoes de variaveis */
declaracoes:
    /* vazio */
    { 
        $$ = criar_no(NO_LISTA_DECLARACOES, NULL); 
    }
    | declaracoes declaracao
    { 
        $$ = $1;
        adicionar_filho($$, $2);
    }
    ;

declaracao:
    tipo lista_identificadores TOKEN_PONTO_VIRGULA
    { 
        $$ = criar_no(NO_DECLARACAO, NULL);
        adicionar_filho($$, $1);
        adicionar_filho($$, $2);
    }
    ;

tipo:
    TOKEN_INTEIRO
    { 
        $$ = criar_no(NO_TIPO_INTEIRO, "inteiro"); 
    }
    | TOKEN_REAL
    { 
        $$ = criar_no(NO_TIPO_REAL, "real"); 
    }
    ;

lista_identificadores:
    TOKEN_IDENTIFICADOR
    { 
        $$ = criar_no(NO_LISTA_IDENTIFICADORES, NULL);
        No* id = criar_no(NO_IDENTIFICADOR, $1);
        adicionar_filho($$, id);
    }
    | lista_identificadores TOKEN_VIRGULA TOKEN_IDENTIFICADOR
    { 
        $$ = $1;
        No* id = criar_no(NO_IDENTIFICADOR, $3);
        adicionar_filho($$, id);
    }
    ;

/* Bloco de comandos */
bloco:
    TOKEN_ABRE_CHAVE comandos TOKEN_FECHA_CHAVE
    { 
        $$ = criar_no(NO_BLOCO, NULL);
        adicionar_filho($$, $2);
    }
    ;

comandos:
    /* vazio */
    { 
        $$ = criar_no(NO_LISTA_COMANDOS, NULL); 
    }
    | comandos comando
    { 
        $$ = $1;
        adicionar_filho($$, $2);
    }
    ;

/* Comandos da linguagem - CORRIGIDO: aceita comando OU bloco */
comando:
    atribuicao
    { $$ = $1; }
    | entrada
    { $$ = $1; }
    | saida
    { $$ = $1; }
    | selecao
    { $$ = $1; }
    | repeticao_enquanto
    { $$ = $1; }
    | repeticao_repita
    { $$ = $1; }
    | bloco
    { $$ = $1; }
    ;

/* Comando de atribuicao */
atribuicao:
    TOKEN_IDENTIFICADOR TOKEN_ATRIBUICAO expressao TOKEN_PONTO_VIRGULA
    { 
        $$ = criar_no(NO_ATRIBUICAO, NULL);
        No* id = criar_no(NO_IDENTIFICADOR, $1);
        adicionar_filho($$, id);
        adicionar_filho($$, $3);
    }
    ;

/* Comando de entrada - CORRIGIDO: com parenteses obrigatorios */
entrada:
    TOKEN_LER TOKEN_ABRE_PAREN TOKEN_IDENTIFICADOR TOKEN_FECHA_PAREN TOKEN_PONTO_VIRGULA
    { 
        $$ = criar_no(NO_LER, NULL);
        No* id = criar_no(NO_IDENTIFICADOR, $3);
        adicionar_filho($$, id);
    }
    ;

/* Comando de saida - CORRIGIDO: com parenteses obrigatorios */
saida:
    TOKEN_MOSTRAR TOKEN_ABRE_PAREN expressao TOKEN_FECHA_PAREN TOKEN_PONTO_VIRGULA
    { 
        $$ = criar_no(NO_MOSTRAR, NULL);
        adicionar_filho($$, $3);
    }
    ;

/* Comando de selecao - CORRIGIDO: aceita comando OU bloco */
selecao:
    TOKEN_SE expressao TOKEN_ENTAO comando
    { 
        $$ = criar_no(NO_SE, NULL);
        adicionar_filho($$, $2);
        adicionar_filho($$, $4);
    }
    | TOKEN_SE expressao TOKEN_ENTAO comando TOKEN_SENAO comando
    { 
        $$ = criar_no(NO_SE_SENAO, NULL);
        adicionar_filho($$, $2);
        adicionar_filho($$, $4);
        adicionar_filho($$, $6);
    }
    ;

/* Comando de repeticao enquanto - CORRIGIDO: aceita comando OU bloco */
repeticao_enquanto:
    TOKEN_ENQUANTO TOKEN_ABRE_PAREN expressao TOKEN_FECHA_PAREN comando
    { 
        $$ = criar_no(NO_ENQUANTO, NULL);
        adicionar_filho($$, $3);
        adicionar_filho($$, $5);
    }
    ;

/* Comando de repeticao repita-ate - CORRIGIDO: aceita comando OU bloco */
repeticao_repita:
    TOKEN_REPITA comando TOKEN_ATE expressao TOKEN_PONTO_VIRGULA
    { 
        $$ = criar_no(NO_REPITA, NULL);
        adicionar_filho($$, $2);
        adicionar_filho($$, $4);
    }
    ;

/* Expressoes */
expressao:
    expressao_logica
    { $$ = $1; }
    ;

expressao_logica:
    expressao_relacional
    { $$ = $1; }
    | expressao_logica TOKEN_E expressao_relacional
    { 
        $$ = criar_no(NO_OPERADOR_LOGICO, "&&");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    | expressao_logica TOKEN_OU expressao_relacional
    { 
        $$ = criar_no(NO_OPERADOR_LOGICO, "||");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    ;

expressao_relacional:
    expressao_aritmetica
    { $$ = $1; }
    | expressao_aritmetica TOKEN_MENOR expressao_aritmetica
    { 
        $$ = criar_no(NO_OPERADOR_RELACIONAL, "<");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    | expressao_aritmetica TOKEN_MENOR_IGUAL expressao_aritmetica
    { 
        $$ = criar_no(NO_OPERADOR_RELACIONAL, "<=");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    | expressao_aritmetica TOKEN_MAIOR expressao_aritmetica
    { 
        $$ = criar_no(NO_OPERADOR_RELACIONAL, ">");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    | expressao_aritmetica TOKEN_MAIOR_IGUAL expressao_aritmetica
    { 
        $$ = criar_no(NO_OPERADOR_RELACIONAL, ">=");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    | expressao_aritmetica TOKEN_IGUAL expressao_aritmetica
    { 
        $$ = criar_no(NO_OPERADOR_RELACIONAL, "==");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    | expressao_aritmetica TOKEN_DIFERENTE expressao_aritmetica
    { 
        $$ = criar_no(NO_OPERADOR_RELACIONAL, "!=");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    ;

expressao_aritmetica:
    termo
    { $$ = $1; }
    | expressao_aritmetica TOKEN_SOMA termo
    { 
        $$ = criar_no(NO_OPERADOR_ARITMETICO, "+");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    | expressao_aritmetica TOKEN_SUBTRACAO termo
    { 
        $$ = criar_no(NO_OPERADOR_ARITMETICO, "-");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    ;

termo:
    fator
    { $$ = $1; }
    | termo TOKEN_MULTIPLICACAO fator
    { 
        $$ = criar_no(NO_OPERADOR_ARITMETICO, "*");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    | termo TOKEN_DIVISAO fator
    { 
        $$ = criar_no(NO_OPERADOR_ARITMETICO, "/");
        adicionar_filho($$, $1);
        adicionar_filho($$, $3);
    }
    ;

fator:
    TOKEN_IDENTIFICADOR
    { 
        $$ = criar_no(NO_IDENTIFICADOR, $1);
    }
    | TOKEN_NUMERO_INTEIRO
    { 
        $$ = criar_no(NO_NUMERO_INTEIRO, $1);
    }
    | TOKEN_NUMERO_REAL
    { 
        $$ = criar_no(NO_NUMERO_REAL, $1);
    }
    | TOKEN_ABRE_PAREN expressao TOKEN_FECHA_PAREN
    { 
        $$ = $2;
    }
    ;

%%

/* ============================================================================
   FUNCOES AUXILIARES
   ============================================================================ */

/* Funcao de tratamento de erros sintaticos */
void yyerror(const char* s) {
    erros_sintaticos++;
    printf("\n*** ERRO SINTATICO na linha %d: %s ***\n", linha, s);
    printf("    Proximo ao token: %s\n", yytext);
}

/* Funcao principal */
int main(int argc, char* argv[]) {
    FILE* arquivo;
    FILE* arquivo_saida;
    char* nome_arquivo = NULL;
    
    printf("=================================================\n");
    printf("  ANALISADOR SEMANTICO PARA A LINGUAGEM P-\n");
    printf("=================================================\n\n");
    
    // Processa argumentos
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--mostrar-arvore") == 0 || strcmp(argv[i], "-a") == 0) {
            mostrar_arvore = 1;
        } else {
            nome_arquivo = argv[i];
        }
    }
    
    // Abre arquivo
    if (nome_arquivo) {
        arquivo = fopen(nome_arquivo, "r");
        if (!arquivo) {
            printf("Erro: Nao foi possivel abrir o arquivo %s\n", nome_arquivo);
            return 1;
        }
        printf("Analisando arquivo: %s\n\n", nome_arquivo);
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
    
    printf("Fase 1: Analise Lexica e Sintatica...\n");
    printf("-------------------------------------------------\n");
    
    // Inicializa tabela de simbolos
    tabela_simbolos = criar_tabela_simbolos();
    
    // Chama o parser (constroi a AST)
    int resultado = yyparse();
    
    if (arquivo) {
        fclose(arquivo);
    }
    
    printf("-------------------------------------------------\n");
    
    if (resultado != 0 || erros_sintaticos > 0) {
        printf("\nPrograma com ERROS SINTATICOS!\n");
        printf("Total de erros sintaticos: %d\n", erros_sintaticos);
        
        // Libera memoria
        if (raiz_ast) {
            liberar_ast(raiz_ast);
        }
        if (tabela_simbolos) {
            liberar_tabela_simbolos(tabela_simbolos);
        }
        
        return 1;
    }
    
    printf("\nAnalise sintatica: OK\n");
    printf("AST construida com sucesso!\n\n");
    
    // ========================================================================
    // FASE 2: ANALISE SEMANTICA
    // ========================================================================
    
    printf("Fase 2: Analise Semantica...\n");
    printf("-------------------------------------------------\n");
    
    // Faz copia da AST original antes de ajustes
    ast_original = copiar_ast(raiz_ast);
    
    // Realiza analise semantica
    analisar_semantica(raiz_ast);
    
    printf("-------------------------------------------------\n");
    
    if (erros_semanticos > 0) {
        printf("\nPrograma com ERROS SEMANTICOS!\n");
        printf("Total de erros semanticos: %d\n", erros_semanticos);
    } else {
        printf("\nAnalise semantica: OK\n");
    }
    
    // ========================================================================
    // GERACAO DO ARQUIVO DE SAIDA
    // ========================================================================
    
    arquivo_saida = fopen("analise_semantica.txt", "w");
    if (!arquivo_saida) {
        printf("Erro: Nao foi possivel criar arquivo de saida\n");
    } else {
        fprintf(arquivo_saida, "=================================================\n");
        fprintf(arquivo_saida, "  RESULTADO DA ANALISE SEMANTICA - LINGUAGEM P-\n");
        fprintf(arquivo_saida, "=================================================\n\n");
        
        if (erros_semanticos > 0) {
            fprintf(arquivo_saida, "PROGRAMA COM ERROS SEMANTICOS\n");
            fprintf(arquivo_saida, "Total de erros: %d\n\n", erros_semanticos);
            fprintf(arquivo_saida, "(Veja os erros detalhados na saida do console)\n\n");
        } else {
            fprintf(arquivo_saida, "PROGRAMA SEMANTICAMENTE CORRETO\n\n");
        }
        
        // Salva AST original
        fprintf(arquivo_saida, "=================================================\n");
        fprintf(arquivo_saida, "   ARVORE SINTATICA ABSTRATA (AST) - ORIGINAL\n");
        fprintf(arquivo_saida, "=================================================\n\n");
        
        imprimir_ast_arquivo(arquivo_saida, ast_original, 0);
        
        fprintf(arquivo_saida, "\n");
        
        // Salva AST ajustada
        fprintf(arquivo_saida, "=================================================\n");
        fprintf(arquivo_saida, "  ARVORE SINTATICA ABSTRATA (AST) - AJUSTADA\n");
        fprintf(arquivo_saida, "=================================================\n\n");
        
        imprimir_ast_arquivo(arquivo_saida, raiz_ast, 0);
        
        fprintf(arquivo_saida, "\n");
        
        // Salva tabela de simbolos
        imprimir_tabela_simbolos_arquivo(arquivo_saida, tabela_simbolos);
        
        fclose(arquivo_saida);
        
        printf("\n=================================================\n");
        printf("Arquivo 'analise_semantica.txt' gerado com sucesso!\n");
        printf("=================================================\n");
    }
    
    // Mostra resultados na tela se solicitado
    if (mostrar_arvore) {
        printf("\n=================================================\n");
        printf("       ARVORE SINTATICA ABSTRATA (AST)\n");
        printf("           ORIGINAL (antes do ajuste)\n");
        printf("=================================================\n\n");
        imprimir_ast(ast_original, 0);
        
        printf("\n=================================================\n");
        printf("       ARVORE SINTATICA ABSTRATA (AST)\n");
        printf("          AJUSTADA (apos analise semantica)\n");
        printf("=================================================\n\n");
        imprimir_ast(raiz_ast, 0);
    }
    
    // Mostra tabela de simbolos
    imprimir_tabela_simbolos(tabela_simbolos);
    
    // Libera memoria
    if (raiz_ast) {
        liberar_ast(raiz_ast);
    }
    if (ast_original) {
        liberar_ast(ast_original);
    }
    if (tabela_simbolos) {
        liberar_tabela_simbolos(tabela_simbolos);
    }
    
    printf("\n=================================================\n");
    if (erros_semanticos == 0) {
        printf("    ANALISE CONCLUIDA COM SUCESSO!\n");
        printf("=================================================\n");
        return 0;
    } else {
        printf("    ANALISE CONCLUIDA COM ERROS!\n");
        printf("=================================================\n");
        return 1;
    }
}
