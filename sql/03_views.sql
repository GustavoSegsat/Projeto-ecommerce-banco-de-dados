-- 3 views com JOIN e GROUP BY

CREATE OR REPLACE VIEW vw_vendas_agregadas_por_produto AS
SELECT
    p.id AS produto_id,
    p.nome AS produto_nome,
    ve.nome AS vendedor_nome,
    COUNT(iv.id) AS linhas_de_venda,
    SUM(iv.quantidade) AS quantidade_total_vendida,
    SUM(iv.quantidade * iv.valor_unitario) AS receita_total
FROM produto p
JOIN vendedor ve ON ve.id = p.id_vendedor
LEFT JOIN item_venda iv ON iv.produto_id = p.id
GROUP BY p.id, p.nome, ve.nome;

CREATE OR REPLACE VIEW vw_volume_por_transportadora AS
SELECT
    t.id AS transportadora_id,
    t.nome AS transportadora,
    t.cidade,
    COUNT(v.id) AS total_entregas,
    COALESCE(SUM(v.valor_frete), 0) AS receita_frete,
    COALESCE(SUM(v.valor_total), 0) AS valor_mercadorias_movimentadas
FROM transportadora t
LEFT JOIN venda v ON v.transportadora_id = t.id
GROUP BY t.id, t.nome, t.cidade;

CREATE OR REPLACE VIEW vw_desempenho_vendedor_mes AS
SELECT
    ve.id AS vendedor_id,
    ve.nome AS vendedor,
    DATE_TRUNC('month', v.data_hora) AS mes,
    COUNT(DISTINCT v.id) AS pedidos,
    SUM(iv.quantidade * iv.valor_unitario) AS receita_itens
FROM vendedor ve
JOIN produto p ON p.id_vendedor = ve.id
JOIN item_venda iv ON iv.produto_id = p.id
JOIN venda v ON v.id = iv.venda_id
GROUP BY ve.id, ve.nome, DATE_TRUNC('month', v.data_hora);
