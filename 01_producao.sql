-- 01: BANCO DE PRODUÇÃO (modelo relacional) + dados de exemplo
-- Executar com psql (no pgAdmin: crie o banco e abra o Query Tool nele)
CREATE DATABASE loja_producao;
\c loja_producao

CREATE TABLE clientes (
  cliente_id SERIAL PRIMARY KEY,
  nome       VARCHAR(100) NOT NULL,
  cidade     VARCHAR(60)  NOT NULL,
  uf         CHAR(2)      NOT NULL
);
CREATE TABLE categorias (
  categoria_id SERIAL PRIMARY KEY,
  nome         VARCHAR(60) NOT NULL
);
CREATE TABLE produtos (
  produto_id   SERIAL PRIMARY KEY,
  categoria_id INT NOT NULL,
  nome         VARCHAR(100)  NOT NULL,
  preco        DECIMAL(10,2) NOT NULL,
  FOREIGN KEY (categoria_id) REFERENCES categorias(categoria_id)
);
CREATE TABLE vendedores (
  vendedor_id SERIAL PRIMARY KEY,
  nome        VARCHAR(100) NOT NULL
);
CREATE TABLE vendas (
  venda_id    SERIAL PRIMARY KEY,
  cliente_id  INT  NOT NULL,
  vendedor_id INT  NOT NULL,
  data_venda  DATE NOT NULL,
  FOREIGN KEY (cliente_id)  REFERENCES clientes(cliente_id),
  FOREIGN KEY (vendedor_id) REFERENCES vendedores(vendedor_id)
);
-- Sem ON DELETE CASCADE: exclua os itens antes da venda
CREATE TABLE itens_venda (
  item_id        SERIAL PRIMARY KEY,
  venda_id       INT NOT NULL,
  produto_id     INT NOT NULL,
  quantidade     INT NOT NULL,
  valor_unitario DECIMAL(10,2) NOT NULL,
  desconto       DECIMAL(10,2) NOT NULL DEFAULT 0,
  FOREIGN KEY (venda_id)   REFERENCES vendas(venda_id),
  FOREIGN KEY (produto_id) REFERENCES produtos(produto_id)
);

INSERT INTO clientes (nome, cidade, uf) VALUES ('Ana Souza','João Pessoa','PB'), ('Bruno Lima','Recife','PE');
INSERT INTO categorias (nome) VALUES ('Informática'), ('Escritório');
INSERT INTO produtos (categoria_id, nome, preco) VALUES (1,'Notebook',3500), (2,'Cadeira',600);
INSERT INTO vendedores (nome) VALUES ('Carla'), ('Diego');
INSERT INTO vendas (cliente_id, vendedor_id, data_venda) VALUES (1,1,'2026-11-05'), (2,2,'2026-11-20');
INSERT INTO itens_venda (venda_id, produto_id, quantidade, valor_unitario, desconto)
VALUES (1,1,1,3500,100), (1,2,2,600,0), (2,2,1,600,50);
