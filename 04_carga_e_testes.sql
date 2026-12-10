-- 04: CARGA INICIAL (a ordem importa: dimensões antes da fato)
\c loja_producao

SELECT carregar_data();
SELECT carregar_cliente();
SELECT carregar_produto();
SELECT carregar_vendedor();
SELECT carregar_fato();

-- TESTES das triggers
INSERT INTO vendas (cliente_id, vendedor_id, data_venda) VALUES (1, 2, '2026-12-10');
INSERT INTO itens_venda (venda_id, produto_id, quantidade, valor_unitario) VALUES (currval('vendas_venda_id_seq'), 1, 2, 3400);
UPDATE categorias SET nome = 'TI' WHERE categoria_id = 1;
UPDATE itens_venda SET quantidade = 3 WHERE item_id = 3;
DELETE FROM itens_venda WHERE item_id = 2;

-- Consulta analítica
SELECT d.ano, d.mes, p.categoria, SUM(f.quantidade) AS qtd, SUM(f.valor_total) AS total
FROM hml.fato_vendas f
JOIN hml.dim_data d    ON d.sk_data = f.sk_data
JOIN hml.dim_produto p ON p.sk_produto = f.sk_produto
GROUP BY d.ano, d.mes, p.categoria
ORDER BY d.ano, d.mes, p.categoria;
