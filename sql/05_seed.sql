-- 5 cargos, transportadoras, vendedores, 20 produtos, 100 clientes

INSERT INTO cargo (nome, descricao) VALUES
    ('Operações', 'Cargo operacional de loja'),
    ('Logística', 'Cargo de apoio logístico'),
    ('Premium', 'Atendimento premium'),
    ('Marketplace', 'Vendas marketplace'),
    ('Gestão', 'Coordenação de equipe');

INSERT INTO transportadora (nome, cidade) VALUES
    ('Rápido Norte', 'São Paulo'),
    ('Express Sul', 'Curitiba'),
    ('Eco Entregas', 'Belo Horizonte');

INSERT INTO vendedor (nome, causa_social, tipo, nota_media, salario, id_cargo) VALUES
    ('Tech Silva ME', 'Tech Silva LTDA', 'Eletrônicos', 4.80, 4200.00, 1),
    ('Casa & Estilo', 'Casa Estilo EIRELI', 'Utilidades', 4.50, 3800.00, 2),
    ('Moda Norte', 'Moda Norte S.A.', 'Vestuário', 4.70, 4500.00, 3),
    ('Market Mix', 'Market Mix LTDA', 'Variados', 4.60, 4000.00, 4);

INSERT INTO produto (nome, descricao, quantidade_estoque, valor, observacoes, id_vendedor) VALUES
    ('Notebook G15', 'Notebook gamer 15"', 40, 4599.99, 'Lacrado', 1),
    ('Mouse sem fio', 'Mouse ergonômico', 200, 89.90, NULL, 1),
    ('Teclado mecânico', 'Switch brown', 120, 349.00, NULL, 1),
    ('Monitor 27"', 'IPS 144Hz', 60, 1899.00, 'DisplayPort', 1),
    ('Headset USB', 'Som 7.1', 90, 259.50, NULL, 1),
    ('Panela antiaderente', '24cm', 150, 79.90, NULL, 2),
    ('Jogo de copos', '6 unidades', 300, 45.00, NULL, 2),
    ('Edredom queen', 'Microfibra', 80, 189.00, NULL, 2),
    ('Organizador multiuso', 'Plástico', 400, 29.90, NULL, 2),
    ('Kit utensílios', '12 peças', 110, 99.00, NULL, 2),
    ('Camiseta básica', 'Algodão', 500, 59.90, NULL, 3),
    ('Calça jeans', 'Corte slim', 220, 189.00, NULL, 3),
    ('Tênis esportivo', 'Numeração variada', 180, 299.00, NULL, 3),
    ('Jaqueta corta-vento', 'Impermeável', 95, 249.00, NULL, 3),
    ('Boné bordado', 'Ajustável', 600, 49.90, NULL, 3),
    ('Livro SQL Prático', 'Capa comum', 400, 97.00, NULL, 4),
    ('Caderno universitário', '96 folhas', 800, 22.50, NULL, 4),
    ('Caneta esferográfica', 'Caixa 50', 1200, 35.00, NULL, 4),
    ('Mochila escolar', 'Reforçada', 250, 129.00, NULL, 4),
    ('Powerbank 20000', 'USB-C', 140, 179.90, NULL, 4);

INSERT INTO cliente (nome, idade, sexo, data_nascimento)
SELECT
    'Cliente ' || LPAD(g::text, 3, '0'),
    18 + (g % 52),
    CASE WHEN g % 3 = 0 THEN 'M' WHEN g % 3 = 1 THEN 'F' ELSE 'O' END,
    DATE '1975-01-01' + (g * 137 % 16000)
FROM generate_series(1, 100) AS g;
