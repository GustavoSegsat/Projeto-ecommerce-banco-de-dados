-- Usuários do banco (papéis) — execute como superusuário (postgres)

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bdii_admin') THEN
        CREATE ROLE bdii_admin LOGIN PASSWORD 'bdii_admin';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bdii_gerente') THEN
        CREATE ROLE bdii_gerente LOGIN PASSWORD 'bdii_gerente';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'bdii_funcionario') THEN
        CREATE ROLE bdii_funcionario LOGIN PASSWORD 'bdii_funcionario';
    END IF;
END
$$;

GRANT CONNECT ON DATABASE ecommerce_bdii TO bdii_admin;
GRANT CONNECT ON DATABASE ecommerce_bdii TO bdii_gerente;
GRANT CONNECT ON DATABASE ecommerce_bdii TO bdii_funcionario;

GRANT USAGE ON SCHEMA public TO bdii_admin;
GRANT USAGE ON SCHEMA public TO bdii_gerente;
GRANT USAGE ON SCHEMA public TO bdii_funcionario;

GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO bdii_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO bdii_admin;

GRANT SELECT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO bdii_gerente;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO bdii_gerente;

GRANT SELECT, INSERT ON venda, item_venda TO bdii_funcionario;
GRANT SELECT ON produto, cliente, transportadora TO bdii_funcionario;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO bdii_funcionario;

ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO bdii_admin;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO bdii_admin;
