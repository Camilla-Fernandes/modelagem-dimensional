# Modelagem dimensional entre bancos (PostgreSQL)

Projeto de uma loja com dois bancos:

- `loja_producao`: cadastros e vendas.
- `loja_homologacao`: esquema estrela (`dim_data`, `dim_cliente`, `dim_produto`, `dim_vendedor` e `fato_vendas`).

Views organizam os dados e triggers alimentam a homologação por meio da extensão `postgres_fdw`.

## Como executar

Antes, troque `SUA_SENHA` em `03_fdw_views_triggers.sql` pela senha do seu usuário (não publique a senha real).

Execute com `psql`, nesta ordem:

1. `01_producao.sql`
2. `02_homologacao_dimensoes_fatos.sql`
3. `03_fdw_views_triggers.sql`
4. `04_carga_e_testes.sql`
