-- Procedimentos (funções SQL)

CREATE OR REPLACE FUNCTION reajuste_salario(p_percentual NUMERIC, p_id_cargo INT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_percentual IS NULL OR p_id_cargo IS NULL THEN
        RAISE EXCEPTION 'Percentual e cargo são obrigatórios';
    END IF;
    UPDATE vendedor
    SET salario = round(salario * (1 + p_percentual / 100.0), 2)
    WHERE id_cargo = p_id_cargo;
END;
$$;

CREATE OR REPLACE FUNCTION sorteio_premio()
RETURNS TABLE (
    cliente_id INT,
    nome_cliente TEXT,
    valor_voucher NUMERIC,
    mensagem TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    r RECORD;
    vv NUMERIC;
BEGIN
    SELECT c.id, c.nome INTO r FROM cliente c ORDER BY random() LIMIT 1;
    IF NOT FOUND THEN
        RETURN;
    END IF;

    IF EXISTS (SELECT 1 FROM cliente_especial ce WHERE ce.cliente_id = r.id) THEN
        vv := 200;
    ELSE
        vv := 100;
    END IF;

    RETURN QUERY SELECT r.id,
                        r.nome::TEXT,
                        vv,
                        format(
                            'Cliente sorteado: %s - voucher de R$ %s%s',
                            r.nome,
                            vv,
                            CASE WHEN vv = 200 THEN ' (cliente especial)' ELSE '' END
                        )::TEXT;
END;
$$;

CREATE OR REPLACE FUNCTION realizar_venda(
    p_cliente_id INT,
    p_transportadora_id INT,
    p_endereco_destino TEXT,
    p_valor_frete NUMERIC,
    p_itens JSONB
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_venda_id INT;
    el JSONB;
    pid INT;
    qtd INT;
    preco NUMERIC;
    est INT;
    i INT;
BEGIN
    IF p_itens IS NULL OR jsonb_array_length(p_itens) = 0 THEN
        RAISE EXCEPTION 'A venda deve ter ao menos um produto';
    END IF;

    INSERT INTO venda (cliente_id, transportadora_id, endereco_destino, valor_frete)
    VALUES (p_cliente_id, p_transportadora_id, p_endereco_destino, COALESCE(p_valor_frete, 0))
    RETURNING id INTO v_venda_id;

    FOR i IN 0 .. jsonb_array_length(p_itens) - 1
    LOOP
        el := p_itens->i;
        pid := (el->>'produto_id')::INT;
        qtd := (el->>'quantidade')::INT;
        preco := (el->>'valor_unitario')::NUMERIC;

        SELECT quantidade_estoque INTO est FROM produto WHERE id = pid FOR UPDATE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Produto % não existe', pid;
        END IF;
        IF est < qtd THEN
            RAISE EXCEPTION 'Estoque insuficiente para o produto %', pid;
        END IF;

        INSERT INTO item_venda (venda_id, produto_id, quantidade, valor_unitario)
        VALUES (v_venda_id, pid, qtd, preco);

        UPDATE produto
        SET quantidade_estoque = quantidade_estoque - qtd
        WHERE id = pid;
    END LOOP;

    RETURN v_venda_id;
END;
$$;

CREATE OR REPLACE FUNCTION estatisticas_vendas()
RETURNS TABLE (
    indicador TEXT,
    valor TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    id_mais INT;
    id_menos INT;
    nome_mais TEXT;
    nome_menos TEXT;
    vend_mais TEXT;
    vend_menos TEXT;
    qtd_mais BIGINT;
    qtd_menos BIGINT;
    rec_mais NUMERIC;
    rec_menos NUMERIC;
    mes_max_mais INT;
    mes_min_mais INT;
    mes_max_menos INT;
    mes_min_menos INT;
BEGIN
    SELECT p.id, p.nome, ve.nome, SUM(iv.quantidade)::BIGINT
    INTO id_mais, nome_mais, vend_mais, qtd_mais
    FROM item_venda iv
    JOIN produto p ON p.id = iv.produto_id
    JOIN vendedor ve ON ve.id = p.id_vendedor
    GROUP BY p.id, p.nome, ve.nome
    ORDER BY SUM(iv.quantidade) DESC
    LIMIT 1;

    IF FOUND THEN
        SELECT SUM(iv.quantidade * iv.valor_unitario)
        INTO rec_mais
        FROM item_venda iv
        WHERE iv.produto_id = id_mais;

        SELECT EXTRACT(MONTH FROM v.data_hora)::INT
        INTO mes_max_mais
        FROM item_venda iv
        JOIN venda v ON v.id = iv.venda_id
        WHERE iv.produto_id = id_mais
        GROUP BY EXTRACT(MONTH FROM v.data_hora)
        ORDER BY SUM(iv.quantidade) DESC
        LIMIT 1;

        SELECT EXTRACT(MONTH FROM v.data_hora)::INT
        INTO mes_min_mais
        FROM item_venda iv
        JOIN venda v ON v.id = iv.venda_id
        WHERE iv.produto_id = id_mais
        GROUP BY EXTRACT(MONTH FROM v.data_hora)
        ORDER BY SUM(iv.quantidade) ASC
        LIMIT 1;
    END IF;

    SELECT p.id, p.nome, ve.nome, SUM(iv.quantidade)::BIGINT
    INTO id_menos, nome_menos, vend_menos, qtd_menos
    FROM item_venda iv
    JOIN produto p ON p.id = iv.produto_id
    JOIN vendedor ve ON ve.id = p.id_vendedor
    GROUP BY p.id, p.nome, ve.nome
    ORDER BY SUM(iv.quantidade) ASC
    LIMIT 1;

    IF FOUND THEN
        SELECT SUM(iv.quantidade * iv.valor_unitario)
        INTO rec_menos
        FROM item_venda iv
        WHERE iv.produto_id = id_menos;

        SELECT EXTRACT(MONTH FROM v.data_hora)::INT
        INTO mes_max_menos
        FROM item_venda iv
        JOIN venda v ON v.id = iv.venda_id
        WHERE iv.produto_id = id_menos
        GROUP BY EXTRACT(MONTH FROM v.data_hora)
        ORDER BY SUM(iv.quantidade) DESC
        LIMIT 1;

        SELECT EXTRACT(MONTH FROM v.data_hora)::INT
        INTO mes_min_menos
        FROM item_venda iv
        JOIN venda v ON v.id = iv.venda_id
        WHERE iv.produto_id = id_menos
        GROUP BY EXTRACT(MONTH FROM v.data_hora)
        ORDER BY SUM(iv.quantidade) ASC
        LIMIT 1;
    END IF;

    IF id_mais IS NULL THEN
        RETURN QUERY SELECT 'Produto mais vendido'::TEXT, '(sem vendas)'::TEXT;
        RETURN QUERY SELECT 'Vendedor do produto mais vendido'::TEXT, '-'::TEXT;
        RETURN QUERY SELECT 'Produto menos vendido'::TEXT, '(sem vendas)'::TEXT;
        RETURN QUERY SELECT 'Valor ganho (mais vendido)'::TEXT, '0'::TEXT;
        RETURN QUERY SELECT 'Mês maior vendas (mais vendido)'::TEXT, '-'::TEXT;
        RETURN QUERY SELECT 'Mês menor vendas (mais vendido)'::TEXT, '-'::TEXT;
        RETURN QUERY SELECT 'Valor ganho (menos vendido)'::TEXT, '0'::TEXT;
        RETURN QUERY SELECT 'Mês maior vendas (menos vendido)'::TEXT, '-'::TEXT;
        RETURN QUERY SELECT 'Mês menor vendas (menos vendido)'::TEXT, '-'::TEXT;
        RETURN;
    END IF;

    RETURN QUERY SELECT 'Produto mais vendido'::TEXT, format('%s (id %s)', nome_mais, id_mais);
    RETURN QUERY SELECT 'Vendedor do produto mais vendido'::TEXT, COALESCE(vend_mais, '-');
    RETURN QUERY SELECT 'Produto menos vendido'::TEXT, format('%s (id %s)', nome_menos, id_menos);
    RETURN QUERY SELECT 'Valor ganho com o produto mais vendido'::TEXT, COALESCE(rec_mais, 0)::TEXT;
    RETURN QUERY SELECT 'Mês de maior vendas (produto mais vendido)'::TEXT, COALESCE(mes_max_mais::TEXT, '-');
    RETURN QUERY SELECT 'Mês de menor vendas (produto mais vendido)'::TEXT, COALESCE(mes_min_mais::TEXT, '-');
    RETURN QUERY SELECT 'Valor ganho com o produto menos vendido'::TEXT, COALESCE(rec_menos, 0)::TEXT;
    RETURN QUERY SELECT 'Mês de maior vendas (produto menos vendido)'::TEXT, COALESCE(mes_max_menos::TEXT, '-');
    RETURN QUERY SELECT 'Mês de menor vendas (produto menos vendido)'::TEXT, COALESCE(mes_min_menos::TEXT, '-');
END;
$$;
