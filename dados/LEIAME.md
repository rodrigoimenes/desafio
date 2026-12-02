# Dados

Dados fictícios de cinco lojas de shopping da Rede Aurora. Nenhuma pessoa ou loja é real.
Use só os da loja do seu cartão.

Os CSV usam vírgula como separador e UTF-8. No Excel, abra por Dados > De Texto/CSV.

| Arquivo | O que é |
| --- | --- |
| `lojas.csv` | Cada loja: nome, cidade, tipo, gerente e se abre aos domingos |
| `colaboradores.csv` | Quem trabalha em cada loja: cargo, data de admissão e anotações do gerente |
| `cobertura_minima.csv` | Quantas pessoas cada loja precisa ter, no mínimo, em cada dia da semana |
| `ferias.csv` | Quem tem férias no período, do primeiro ao último dia, inclusive |

## Colunas

**`colaboradores.csv`**

| Coluna | O que é |
| --- | --- |
| `colaborador_id` | O código da pessoa, usado na escala |
| `cargo` | `gerente` ou `vendedor` |
| `data_admissao` | Quando a pessoa entrou na loja |
| `anotacao_do_gerente` | O que o gerente anotou sobre a pessoa, do jeito que ele escreveu. Pode estar vazio |

**`cobertura_minima.csv`**

Uma linha por loja e uma coluna por dia da semana, de `seg` a `dom`, com o número mínimo de pessoas trabalhando.
