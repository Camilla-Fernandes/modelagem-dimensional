-- 03: CONEXÃO ENTRE BANCOS (postgres_fdw), VIEWS e TRIGGERS
\c loja_producao

CREATE EXTENSION postgres_fdw;
CREATE SERVER srv_hml FOREIGN DATA WRAPPER postgres_fdw
  OPTIONS (host 'localhost', port '5432', dbname 'loja_homologacao');
-- AJUSTE o usuário e a senha
CREATE USER MAPPING FOR CURRENT_USER SERVER srv_hml
  OPTIONS (user 'postgres', password 'SUA_SENHA');

-- hml: espelho das tabelas da homologação (consulta e atualização)
CREATE SCHEMA hml;
IMPORT FOREIGN SCHEMA public FROM SERVER srv_hml INTO hml;

-- carga: usadas no INSERT das dimensões, sem a chave substituta,
-- para que ela seja gerada pelo SERIAL na homologação
CREATE SCHEMA carga;
CREATE FOREIGN TABLE carga.dim_cliente (cliente_id int, nome varchar(100), cidade varchar(60), uf char(2))
  SERVER srv_hml OPTIONS (schema_name 'public', table_name 'dim_cliente');
CREATE FOREIGN TABLE carga.dim_produto (produto_id int, nome varchar(100), categoria varchar(60), preco_tabela numeric(10,2))
  SERVER srv_hml OPTIONS (schema_name 'public', table_name 'dim_produto');
CREATE FOREIGN TABLE carga.dim_vendedor (vendedor_id int, nome varchar(100))
  SERVER srv_hml OPTIONS (schema_name 'public', table_name 'dim_vendedor');

CREATE VIEW vw_dim_data AS
SELECT venda_id, to_char(data_venda,'YYYYMMDD')::int AS sk_data,
       data_venda AS data, EXTRACT(DAY FROM data_venda)::int AS dia, EXTRACT(MONTH FROM data_venda)::int AS mes,
       EXTRACT(QUARTER FROM data_venda)::int AS trimestre, EXTRACT(YEAR FROM data_venda)::int AS ano
FROM vendas;

CREATE VIEW vw_dim_cliente AS
SELECT cliente_id, nome, cidade, uf FROM clientes;

CREATE VIEW vw_dim_produto AS
SELECT p.produto_id, p.nome, c.nome AS categoria, p.preco AS preco_tabela, p.categoria_id
FROM produtos p JOIN categorias c ON c.categoria_id = p.categoria_id;

CREATE VIEW vw_dim_vendedor AS
SELECT vendedor_id, nome FROM vendedores;

CREATE VIEW vw_fato_vendas AS
SELECT i.item_id, i.venda_id,
       to_char(v.data_venda,'YYYYMMDD')::int AS sk_data,
       dc.sk_cliente, dp.sk_produto, dv.sk_vendedor,
       i.quantidade, i.valor_unitario, i.desconto,
       i.quantidade * i.valor_unitario - i.desconto AS valor_total
FROM itens_venda i
JOIN vendas v ON v.venda_id = i.venda_id
JOIN hml.dim_cliente  dc ON dc.cliente_id  = v.cliente_id
JOIN hml.dim_produto  dp ON dp.produto_id  = i.produto_id
JOIN hml.dim_vendedor dv ON dv.vendedor_id = v.vendedor_id;

-- Funções de carga: atualiza o que existe e insere o que falta
-- (tabelas estrangeiras não aceitam ON CONFLICT DO UPDATE)
CREATE FUNCTION carregar_data(p_id int DEFAULT NULL) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  UPDATE hml.dim_data d SET data = s.data, dia = s.dia, mes = s.mes, trimestre = s.trimestre, ano = s.ano
  FROM vw_dim_data s
  WHERE d.sk_data = s.sk_data AND (p_id IS NULL OR s.venda_id = p_id);

  INSERT INTO hml.dim_data (sk_data, data, dia, mes, trimestre, ano)
  SELECT DISTINCT s.sk_data, s.data, s.dia, s.mes, s.trimestre, s.ano FROM vw_dim_data s
  WHERE (p_id IS NULL OR s.venda_id = p_id)
    AND NOT EXISTS (SELECT 1 FROM hml.dim_data d WHERE d.sk_data = s.sk_data);
END $$;

CREATE FUNCTION carregar_cliente(p_id int DEFAULT NULL) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  UPDATE hml.dim_cliente d SET nome = s.nome, cidade = s.cidade, uf = s.uf
  FROM vw_dim_cliente s
  WHERE d.cliente_id = s.cliente_id AND (p_id IS NULL OR s.cliente_id = p_id);

  INSERT INTO carga.dim_cliente (cliente_id, nome, cidade, uf)
  SELECT DISTINCT s.cliente_id, s.nome, s.cidade, s.uf FROM vw_dim_cliente s
  WHERE (p_id IS NULL OR s.cliente_id = p_id)
    AND NOT EXISTS (SELECT 1 FROM hml.dim_cliente d WHERE d.cliente_id = s.cliente_id);
END $$;

CREATE FUNCTION carregar_produto(p_id int DEFAULT NULL) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  UPDATE hml.dim_produto d SET nome = s.nome, categoria = s.categoria, preco_tabela = s.preco_tabela
  FROM vw_dim_produto s
  WHERE d.produto_id = s.produto_id AND (p_id IS NULL OR s.produto_id = p_id);

  INSERT INTO carga.dim_produto (produto_id, nome, categoria, preco_tabela)
  SELECT DISTINCT s.produto_id, s.nome, s.categoria, s.preco_tabela FROM vw_dim_produto s
  WHERE (p_id IS NULL OR s.produto_id = p_id)
    AND NOT EXISTS (SELECT 1 FROM hml.dim_produto d WHERE d.produto_id = s.produto_id);
END $$;

CREATE FUNCTION carregar_vendedor(p_id int DEFAULT NULL) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  UPDATE hml.dim_vendedor d SET nome = s.nome
  FROM vw_dim_vendedor s
  WHERE d.vendedor_id = s.vendedor_id AND (p_id IS NULL OR s.vendedor_id = p_id);

  INSERT INTO carga.dim_vendedor (vendedor_id, nome)
  SELECT DISTINCT s.vendedor_id, s.nome FROM vw_dim_vendedor s
  WHERE (p_id IS NULL OR s.vendedor_id = p_id)
    AND NOT EXISTS (SELECT 1 FROM hml.dim_vendedor d WHERE d.vendedor_id = s.vendedor_id);
END $$;

CREATE FUNCTION carregar_fato(p_id int DEFAULT NULL) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  UPDATE hml.fato_vendas d SET venda_id = s.venda_id, sk_data = s.sk_data, sk_cliente = s.sk_cliente, sk_produto = s.sk_produto, sk_vendedor = s.sk_vendedor, quantidade = s.quantidade, valor_unitario = s.valor_unitario, desconto = s.desconto, valor_total = s.valor_total
  FROM vw_fato_vendas s
  WHERE d.item_id = s.item_id AND (p_id IS NULL OR s.item_id = p_id);

  INSERT INTO hml.fato_vendas (item_id, venda_id, sk_data, sk_cliente, sk_produto, sk_vendedor, quantidade, valor_unitario, desconto, valor_total)
  SELECT DISTINCT s.item_id, s.venda_id, s.sk_data, s.sk_cliente, s.sk_produto, s.sk_vendedor, s.quantidade, s.valor_unitario, s.desconto, s.valor_total FROM vw_fato_vendas s
  WHERE (p_id IS NULL OR s.item_id = p_id)
    AND NOT EXISTS (SELECT 1 FROM hml.fato_vendas d WHERE d.item_id = s.item_id);
END $$;

CREATE FUNCTION fn_cliente() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    UPDATE hml.dim_cliente SET ativo = FALSE WHERE cliente_id = OLD.cliente_id;
  ELSE
    PERFORM carregar_cliente(NEW.cliente_id);
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER trg_cliente AFTER INSERT OR UPDATE OR DELETE ON clientes
FOR EACH ROW EXECUTE FUNCTION fn_cliente();

CREATE FUNCTION fn_produto() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    UPDATE hml.dim_produto SET ativo = FALSE WHERE produto_id = OLD.produto_id;
  ELSE
    PERFORM carregar_produto(NEW.produto_id);
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER trg_produto AFTER INSERT OR UPDATE OR DELETE ON produtos
FOR EACH ROW EXECUTE FUNCTION fn_produto();

CREATE FUNCTION fn_vendedor() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    UPDATE hml.dim_vendedor SET ativo = FALSE WHERE vendedor_id = OLD.vendedor_id;
  ELSE
    PERFORM carregar_vendedor(NEW.vendedor_id);
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER trg_vendedor AFTER INSERT OR UPDATE OR DELETE ON vendedores
FOR EACH ROW EXECUTE FUNCTION fn_vendedor();

CREATE FUNCTION fn_categoria() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM carregar_produto(produto_id) FROM produtos
  WHERE categoria_id = NEW.categoria_id;
  RETURN NULL;
END $$;
CREATE TRIGGER trg_categoria AFTER UPDATE ON categorias
FOR EACH ROW EXECUTE FUNCTION fn_categoria();

CREATE FUNCTION fn_venda() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM carregar_data(NEW.venda_id);
  IF TG_OP = 'UPDATE' THEN
    PERFORM carregar_fato(item_id) FROM itens_venda WHERE venda_id = NEW.venda_id;
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER trg_venda AFTER INSERT OR UPDATE ON vendas
FOR EACH ROW EXECUTE FUNCTION fn_venda();

CREATE FUNCTION fn_item() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    DELETE FROM hml.fato_vendas WHERE item_id = OLD.item_id;
  ELSE
    PERFORM carregar_fato(NEW.item_id);
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER trg_item AFTER INSERT OR UPDATE OR DELETE ON itens_venda
FOR EACH ROW EXECUTE FUNCTION fn_item();

