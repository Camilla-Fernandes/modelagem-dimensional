-- 02: BANCO DE HOMOLOGAÇÃO (somente dimensões e fatos, esquema estrela)
CREATE DATABASE loja_homologacao;
\c loja_homologacao

CREATE TABLE dim_data (
  sk_data   INT PRIMARY KEY,          -- AAAAMMDD
  data      DATE NOT NULL UNIQUE,
  dia       INT NOT NULL,
  mes       INT NOT NULL,
  trimestre INT NOT NULL,
  ano       INT NOT NULL
);
CREATE TABLE dim_cliente (
  sk_cliente SERIAL PRIMARY KEY,
  cliente_id INT NOT NULL UNIQUE,     -- chave natural
  nome       VARCHAR(100) NOT NULL,
  cidade     VARCHAR(60)  NOT NULL,
  uf         CHAR(2)      NOT NULL,
  ativo      BOOLEAN NOT NULL DEFAULT TRUE
);
CREATE TABLE dim_produto (
  sk_produto   SERIAL PRIMARY KEY,
  produto_id   INT NOT NULL UNIQUE,
  nome         VARCHAR(100)  NOT NULL,
  categoria    VARCHAR(60)   NOT NULL,
  preco_tabela DECIMAL(10,2) NOT NULL,
  ativo        BOOLEAN NOT NULL DEFAULT TRUE
);
CREATE TABLE dim_vendedor (
  sk_vendedor SERIAL PRIMARY KEY,
  vendedor_id INT NOT NULL UNIQUE,
  nome        VARCHAR(100) NOT NULL,
  ativo       BOOLEAN NOT NULL DEFAULT TRUE
);
-- Grão: uma linha por item de venda
CREATE TABLE fato_vendas (
  item_id        INT PRIMARY KEY,
  venda_id       INT NOT NULL,
  sk_data        INT NOT NULL,
  sk_cliente     INT NOT NULL,
  sk_produto     INT NOT NULL,
  sk_vendedor    INT NOT NULL,
  quantidade     INT NOT NULL,
  valor_unitario DECIMAL(10,2) NOT NULL,
  desconto       DECIMAL(10,2) NOT NULL,
  valor_total    DECIMAL(12,2) NOT NULL,
  FOREIGN KEY (sk_data)     REFERENCES dim_data(sk_data),
  FOREIGN KEY (sk_cliente)  REFERENCES dim_cliente(sk_cliente),
  FOREIGN KEY (sk_produto)  REFERENCES dim_produto(sk_produto),
  FOREIGN KEY (sk_vendedor) REFERENCES dim_vendedor(sk_vendedor)
);
