-- Triggers conforme especificação do projeto

CREATE OR REPLACE FUNCTION fn_item_venda_negocio()
RETURNS TRIGGER AS $$
DECLARE
    v_vid INT;
    v_total NUMERIC(14, 2);
    v_cliente INT;
    ja_cashback BOOLEAN;
    r RECORD;
    v_bonus_linha NUMERIC(14, 2);
    v_total_bonus NUMERIC(14, 2);
    v_total_cb NUMERIC(14, 2);
    ja_registro_bonus BOOLEAN;
BEGIN
    v_vid := COALESCE(NEW.venda_id, OLD.venda_id);

    SELECT COALESCE(SUM(iv.quantidade * iv.valor_unitario), 0)
    INTO v_total
    FROM item_venda iv
    WHERE iv.venda_id = v_vid;

    UPDATE venda
    SET valor_total = v_total
    WHERE id = v_vid
    RETURNING cliente_id, processado_cashback
    INTO v_cliente, ja_cashback;

    IF v_total > 500 AND NOT COALESCE(ja_cashback, FALSE) THEN
        INSERT INTO cliente_especial (cliente_id, cashback)
        VALUES (v_cliente, round(v_total * 0.02, 2))
        ON CONFLICT (cliente_id) DO UPDATE
        SET cashback = cliente_especial.cashback + EXCLUDED.cashback;

        UPDATE venda SET processado_cashback = TRUE WHERE id = v_vid;

        SELECT COALESCE(SUM(cashback), 0) INTO v_total_cb FROM cliente_especial;
        RAISE NOTICE '[Trigger cashback] Valor total necessário para provisionar todo o cashback: R$ %', v_total_cb;
    END IF;

    FOR r IN
        SELECT p.id_vendedor AS vid,
               SUM(iv.quantidade * iv.valor_unitario) AS sub
        FROM item_venda iv
        JOIN produto p ON p.id = iv.produto_id
        WHERE iv.venda_id = v_vid
        GROUP BY p.id_vendedor
    LOOP
        IF r.sub > 1000 THEN
            SELECT EXISTS(
                SELECT 1 FROM venda_bonus_vendedor
                WHERE venda_id = v_vid AND vendedor_id = r.vid
            ) INTO ja_registro_bonus;

            IF NOT ja_registro_bonus THEN
                v_bonus_linha := round(r.sub * 0.05, 2);

                INSERT INTO funcionario_especial (vendedor_id, bonus_acumulado)
                VALUES (r.vid, v_bonus_linha)
                ON CONFLICT (vendedor_id) DO UPDATE
                SET bonus_acumulado = funcionario_especial.bonus_acumulado + EXCLUDED.bonus_acumulado;

                INSERT INTO venda_bonus_vendedor (venda_id, vendedor_id)
                VALUES (v_vid, r.vid);

                SELECT COALESCE(SUM(bonus_acumulado), 0) INTO v_total_bonus FROM funcionario_especial;
                RAISE NOTICE '[Trigger bônus vendedor] Bônus salarial total acumulado a custear: R$ %', v_total_bonus;
            END IF;
        END IF;
    END LOOP;

    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_item_venda_negocio
    AFTER INSERT OR UPDATE OR DELETE ON item_venda
    FOR EACH ROW
    EXECUTE PROCEDURE fn_item_venda_negocio();

CREATE OR REPLACE FUNCTION fn_cliente_especial_remove_zero()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.cashback <= 0 THEN
        DELETE FROM cliente_especial WHERE cliente_id = NEW.cliente_id;
        RETURN NULL;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_cliente_especial_zero
    AFTER UPDATE OF cashback ON cliente_especial
    FOR EACH ROW
    EXECUTE PROCEDURE fn_cliente_especial_remove_zero();
