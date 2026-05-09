"""
Conexão e execução de SQL via psycopg2 — requisito do projeto (consultas ao banco pela biblioteca).
"""

from __future__ import annotations

import os
from pathlib import Path
from typing import Any

import psycopg2
from dotenv import load_dotenv
from psycopg2.extensions import ISOLATION_LEVEL_AUTOCOMMIT

BASE_DIR = Path(__file__).resolve().parent
SQL_DIR = BASE_DIR / "sql"

# Padrões versionados em .env.example; sobrescritos por .env local (opcional)
_exemplo = BASE_DIR / ".env.example"
_local = BASE_DIR / ".env"
if _exemplo.is_file():
    load_dotenv(_exemplo)
if _local.is_file():
    load_dotenv(_local, override=True)

DEFAULT_DATABASE = os.environ.get("PGDATABASE", "ecommerce_bdii")
ADMIN_DATABASE = os.environ.get("PGADMIN_DB", "postgres")


def params(dbname: str | None = None) -> dict[str, Any]:
    return {
        "host": os.environ.get("PGHOST", "localhost"),
        "port": int(os.environ.get("PGPORT", "5432")),
        "user": os.environ.get("PGUSER", "postgres"),
        "password": os.environ.get("PGPASSWORD", "postgres"),
        "dbname": dbname if dbname is not None else DEFAULT_DATABASE,
    }


def connect(dbname: str | None = None):
    return psycopg2.connect(**params(dbname))


def executar_arquivo_sql(cursor, caminho: Path) -> None:
    sql = caminho.read_text(encoding="utf-8")
    cursor.execute(sql)


def criar_banco_e_schema() -> None:
    """Cria o banco (via sessão autocommit no postgres) e aplica 01–05."""
    nome = DEFAULT_DATABASE
    con_admin = connect(ADMIN_DATABASE)
    con_admin.set_isolation_level(ISOLATION_LEVEL_AUTOCOMMIT)
    cur = con_admin.cursor()
    cur.execute(
        """
        SELECT pg_terminate_backend(pid)
        FROM pg_stat_activity
        WHERE datname = %s AND pid <> pg_backend_pid()
        """,
        (nome,),
    )
    cur.execute(f'DROP DATABASE IF EXISTS "{nome}" WITH (FORCE)')
    cur.execute(f'CREATE DATABASE "{nome}" ENCODING \'UTF8\'')
    cur.close()
    con_admin.close()

    ordem = [
        "01_ddl.sql",
        "02_triggers.sql",
        "03_views.sql",
        "04_functions.sql",
        "05_seed.sql",
    ]
    con = connect(nome)
    try:
        cur = con.cursor()
        for arq in ordem:
            executar_arquivo_sql(cur, SQL_DIR / arq)
        con.commit()
        cur.close()
    finally:
        con.close()


def destruir_banco() -> None:
    nome = DEFAULT_DATABASE
    con_admin = connect(ADMIN_DATABASE)
    con_admin.set_isolation_level(ISOLATION_LEVEL_AUTOCOMMIT)
    cur = con_admin.cursor()
    cur.execute(
        """
        SELECT pg_terminate_backend(pid)
        FROM pg_stat_activity
        WHERE datname = %s AND pid <> pg_backend_pid()
        """,
        (nome,),
    )
    cur.execute(f'DROP DATABASE IF EXISTS "{nome}" WITH (FORCE)')
    cur.close()
    con_admin.close()


def aplicar_roles() -> None:
    """Papéis de usuário — exige privilégios de superusuário ou CREATEDB."""
    con = connect(DEFAULT_DATABASE)
    try:
        cur = con.cursor()
        executar_arquivo_sql(cur, SQL_DIR / "06_roles.sql")
        con.commit()
        cur.close()
    finally:
        con.close()


def cadastrar_produto(
    nome: str,
    descricao: str | None,
    quantidade_estoque: int,
    valor: float,
    observacoes: str | None,
    id_vendedor: int,
) -> int:
    sql = """
        INSERT INTO produto (nome, descricao, quantidade_estoque, valor, observacoes, id_vendedor)
        VALUES (%s, %s, %s, %s, %s, %s)
        RETURNING id
    """
    con = connect()
    try:
        cur = con.cursor()
        cur.execute(sql, (nome, descricao, quantidade_estoque, valor, observacoes, id_vendedor))
        rid = cur.fetchone()[0]
        con.commit()
        return rid
    finally:
        con.close()


def cadastrar_cliente(nome: str, idade: int, sexo: str, data_nascimento: str) -> int:
    sql = """
        INSERT INTO cliente (nome, idade, sexo, data_nascimento)
        VALUES (%s, %s, %s, %s)
        RETURNING id
    """
    con = connect()
    try:
        cur = con.cursor()
        cur.execute(sql, (nome, idade, sexo, data_nascimento))
        rid = cur.fetchone()[0]
        con.commit()
        return rid
    finally:
        con.close()


def realizar_venda_sql(
    cliente_id: int,
    transportadora_id: int,
    endereco_destino: str,
    valor_frete: float,
    itens_json: str,
) -> int:
    sql = """
        SELECT realizar_venda(%s, %s, %s, %s, %s::jsonb)
    """
    con = connect()
    try:
        cur = con.cursor()
        cur.execute(sql, (cliente_id, transportadora_id, endereco_destino, valor_frete, itens_json))
        vid = cur.fetchone()[0]
        con.commit()
        return vid
    finally:
        con.close()


def reajuste_salario_sql(percentual: float, id_cargo: int) -> None:
    sql = "SELECT reajuste_salario(%s, %s)"
    con = connect()
    try:
        cur = con.cursor()
        cur.execute(sql, (percentual, id_cargo))
        con.commit()
    finally:
        con.close()


def sorteio_sql():
    sql = "SELECT * FROM sorteio_premio()"
    con = connect()
    try:
        cur = con.cursor()
        cur.execute(sql)
        rows = cur.fetchall()
        return rows
    finally:
        con.close()


def estatisticas_sql():
    sql = "SELECT * FROM estatisticas_vendas()"
    con = connect()
    try:
        cur = con.cursor()
        cur.execute(sql)
        return cur.fetchall()
    finally:
        con.close()


def consultar_sql(query: str, args: tuple | None = None):
    con = connect()
    try:
        cur = con.cursor()
        cur.execute(query, args or ())
        rows = cur.fetchall()
        colnames = [d[0] for d in cur.description] if cur.description else []
        return colnames, rows
    finally:
        con.close()
