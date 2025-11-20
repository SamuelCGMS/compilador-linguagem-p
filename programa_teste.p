/* Programa de teste para o analisador sintatico da linguagem P- */
/* Este programa demonstra todas as construcoes sintaticas da linguagem */

inteiro idade, contador;
real salario, media;

{
    /* Declaracao e inicializacao de variaveis */
    idade = 25;
    salario = 2500.50;
    contador = 0;
    
    /* Estrutura de decisao simples */
    se idade >= 18 entao {
        mostrar(idade);
    }
    
    /* Estrutura de decisao com senao */
    se salario > 2000.0 entao {
        mostrar(salario);
    } senao {
        salario = salario + 500.0;
    }
    
    /* Estrutura de repeticao enquanto */
    enquanto (contador < 5) {
        contador = contador + 1;
        mostrar(contador);
    }
    
    /* Estrutura de repeticao repita-ate */
    repita {
        ler(media);
        contador = contador - 1;
    } ate contador == 0;
    
    /* Operacoes aritmeticas */
    media = (salario + 1000.0) / 2.0;
    idade = idade * 2 - 10;
    
    /* Operacoes logicas e de comparacao */
    se (idade > 30) && (salario <= 3000.0) entao {
        se (media != 0.0) || (contador < 10) entao {
            mostrar(media);
        }
    }
    
    /* Teste de todos os operadores de comparacao */
    se idade < 50 entao {
        se salario > 1000.0 entao {
            se media >= 1500.0 entao {
                se contador <= 5 entao {
                    se idade == 50 entao {
                        se salario != 0.0 entao {
                            mostrar(idade);
                            mostrar(salario);
                            mostrar(media);
                        }
                    }
                }
            }
        }
    }
}