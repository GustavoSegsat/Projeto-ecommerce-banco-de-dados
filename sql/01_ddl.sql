-- Projeto BDII - E-commerce (PostgreSQL)
-- Tabelas do mini mundo

CREATE TABLE cargo (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(120) NOT NULL UNIQUE,
    descricao TEXT
);

CREATE TABLE transportadora (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(150) NOT NULL,
    cidade VARCHAR(100) NOT NULL
);

CREATE TABLE cliente (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(200) NOT NULL,
    idade INT CHECK (idade >= 0 AND idade <= 150),
    sexo CHAR(1) CHECK (sexo IN ('M', 'F', 'O')),
    data_nascimento DATE NOT NULL
);

CREATE TABLE cliente_especial (
    cliente_id INT PRIMARY KEY REFERENCES cliente(id) ON DELETE CASCADE,
    cashback NUMERIC(14, 2) NOT NULL DEFAULT 0
);

CREATE TABLE vendedor (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(200) NOT NULL,
    causa_social VARCHAR(200),
    tipo VARCHAR(80),
    nota_media NUMERIC(4, 2) CHECK (nota_media >= 0 AND nota_media <= 10),
    salario NUMERIC(14, 2) NOT NULL DEFAULT 0 CHECK (salario >= 0),
    id_cargo INT NOT NULL REFERENCES cargo(id)
);

CREATE TABLE funcionario_especial (
    vendedor_id INT PRIMARY KEY REFERENCES vendedor(id) ON DELETE CASCADE,
    bonus_acumulado NUMERIC(14, 2) NOT NULL DEFAULT 0 CHECK (bonus_acumulado >= 0)
);

CREATE TABLE produto (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(200) NOT NULL,
    descricao TEXT,
    quantidade_estoque INT NOT NULL CHECK (quantidade_estoque >= 0),
    valor NUMERIC(14, 2) NOT NULL CHECK (valor >= 0),
    observacoes TEXT,
    id_vendedor INT NOT NULL REFERENCES vendedor(id)
);

CREATE TABLE venda (
    id SERIAL PRIMARY KEY,
    cliente_id INT NOT NULL REFERENCES cliente(id),
    transportadora_id INT NOT NULL REFERENCES transportadora(id),
    data_hora TIMESTAMP NOT NULL DEFAULT NOW(),
    endereco_destino TEXT NOT NULL,
    valor_frete NUMERIC(14, 2) NOT NULL DEFAULT 0 CHECK (valor_frete >= 0),
    valor_total NUMERIC(14, 2) NOT NULL DEFAULT 0,
    processado_cashback BOOLEAN NOT NULL DEFAULT FALSE,
    processado_bonus_vendedor BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE item_venda (
    id SERIAL PRIMARY KEY,
    venda_id INT NOT NULL REFERENCES venda(id) ON DELETE CASCADE,
    produto_id INT NOT NULL REFERENCES produto(id),
    quantidade INT NOT NULL CHECK (quantidade > 0),
    valor_unitario NUMERIC(14, 2) NOT NULL CHECK (valor_unitario >= 0),
    UNIQUE (venda_id, produto_id)
);

-- Evita aplicar o mesmo bônus de vendedor mais de uma vez na mesma venda
CREATE TABLE venda_bonus_vendedor (
    venda_id INT NOT NULL REFERENCES venda(id) ON DELETE CASCADE,
    vendedor_id INT NOT NULL REFERENCES vendedor(id),
    PRIMARY KEY (venda_id, vendedor_id)
);

CREATE INDEX idx_item_venda_venda ON item_venda(venda_id);
CREATE INDEX idx_item_venda_produto ON item_venda(produto_id);
CREATE INDEX idx_venda_data ON venda(data_hora);
CREATE INDEX idx_produto_vendedor ON produto(id_vendedor);
