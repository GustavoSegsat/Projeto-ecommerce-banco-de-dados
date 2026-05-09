"""
Sistema e-commerce — Projeto BDII.
Interação com o PostgreSQL exclusivamente via psycopg2 (SQL enviado ao SGBD).
"""

from __future__ import annotations

import json
import sys

import db


def menu() -> None:
    print(
        """
=== E-commerce BDII (PostgreSQL + Python) ===
1  Criar banco de dados e popular (DDL, triggers, views, procedures, seed)
2  Destruir completamente o banco de dados
3  Cadastrar produto
4  Cadastrar cliente
5  Registrar venda (procedure realizar_venda + triggers + baixa de estoque)
6  Reajuste salarial (procedure)
7  Sorteio de voucher (procedure)
8  Estatísticas de vendas (procedure)
9  Consultar as 3 views
10 Aplicar papéis de usuário (bdii_admin / bdii_gerente / bdii_funcionario)
0  Sair
"""
    )


def opcao_criar() -> None:
    db.criar_banco_e_schema()
    print(f"Banco '{db.DEFAULT_DATABASE}' criado e populado (20 produtos, 5 cargos, 100 clientes).")


def opcao_destruir() -> None:
    conf = input("Confirma DROP do banco? (digite SIM): ").strip()
    if conf != "SIM":
        print("Cancelado.")
        return
    db.destruir_banco()
    print(f"Banco '{db.DEFAULT_DATABASE}' removido.")


def opcao_produto() -> None:
    nome = input("Nome do produto: ").strip()
    descricao = input("Descrição (Enter=vazio): ").strip() or None
    qtd = int(input("Quantidade em estoque: ").strip())
    valor = float(input("Valor unitário: ").replace(",", "."))
    obs = input("Observações (Enter=vazio): ").strip() or None
    vid = int(input("ID do vendedor (1–4 no seed): ").strip())
    pid = db.cadastrar_produto(nome, descricao, qtd, valor, obs, vid)
    print(f"Produto cadastrado com id={pid}.")


def opcao_cliente() -> None:
    nome = input("Nome: ").strip()
    idade = int(input("Idade: ").strip())
    sexo = input("Sexo (M/F/O): ").strip().upper()[:1]
    dn = input("Data de nascimento (AAAA-MM-DD): ").strip()
    cid = db.cadastrar_cliente(nome, idade, sexo, dn)
    print(f"Cliente cadastrado com id={cid}.")


def opcao_venda() -> None:
    cliente_id = int(input("ID do cliente: ").strip())
    transportadora_id = int(input("ID da transportadora (1–3 no seed): ").strip())
    endereco = input("Endereço de destino: ").strip()
    frete = float(input("Valor do frete: ").replace(",", "."))
    print("Itens: informe JSON, ex.: [{\"produto_id\":1,\"quantidade\":1,\"valor_unitario\":4599.99}]")
    raw = input().strip()
    itens = json.loads(raw)
    payload = json.dumps(itens)
    vid = db.realizar_venda_sql(cliente_id, transportadora_id, endereco, frete, payload)
    print(f"Venda registrada: id={vid}. (NOTICE dos triggers pode aparecer acima no servidor.)")


def opcao_reajuste() -> None:
    pct = float(input("Percentual de reajuste (ex.: 10 para 10%): ").replace(",", "."))
    cargo = int(input("ID do cargo (1–5): ").strip())
    db.reajuste_salario_sql(pct, cargo)
    print("Reajuste aplicado aos vendedores do cargo informado.")


def opcao_sorteio() -> None:
    rows = db.sorteio_sql()
    for row in rows:
        print(row)


def opcao_estatisticas() -> None:
    for row in db.estatisticas_sql():
        print(f"{row[0]}: {row[1]}")


def opcao_views() -> None:
    for nome in (
        "vw_vendas_agregadas_por_produto",
        "vw_volume_por_transportadora",
        "vw_desempenho_vendedor_mes",
    ):
        cols, rows = db.consultar_sql(f"SELECT * FROM {nome} LIMIT 15")
        print(f"\n--- {nome} ---")
        print(cols)
        for r in rows:
            print(r)


def opcao_roles() -> None:
    try:
        db.aplicar_roles()
        print("Papéis criados/concedidos (se o usuário tiver permissão).")
    except Exception as e:
        print(f"Falha (normal sem superusuário): {e}")


def main() -> None:
    while True:
        menu()
        op = input("Opção: ").strip()
        if op == "0":
            break
        try:
            if op == "1":
                opcao_criar()
            elif op == "2":
                opcao_destruir()
            elif op == "3":
                opcao_produto()
            elif op == "4":
                opcao_cliente()
            elif op == "5":
                opcao_venda()
            elif op == "6":
                opcao_reajuste()
            elif op == "7":
                opcao_sorteio()
            elif op == "8":
                opcao_estatisticas()
            elif op == "9":
                opcao_views()
            elif op == "10":
                opcao_roles()
            else:
                print("Opção inválida.")
        except Exception as ex:
            print("Erro:", ex)


if __name__ == "__main__":
    main()
    sys.exit(0)
