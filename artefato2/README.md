# Artefato 2 — Trama Conecta

Implementação independente para apresentar os requisitos do Artefato 2 utilizando MySQL 8.4 e Java 17.

## Entrega

| Requisito | Implementação |
|---|---|
| Classe de conexão | `ConexaoBanco.java` |
| Transação de cadastro | `TransacoesArtefato2.cadastrarClientePedidoELote()` |
| Transação de relatório | `TransacoesArtefato2.gerarRelatorio()` |
| Trigger funcionando | `trg_movimentacoes_ai_atualizar_lote_notificar` e verificação em `demonstrarTrigger()` |
| Tabelas, relacionamentos e função | `banco/Trama-Conecta-Banco-Dados-Apresentacao-Professor-MySQL8.sql` |

## Pré-requisitos

Docker com Docker Compose e Java 17 ou superior com Maven 3.9 ou superior.

## Executar

A partir da pasta `artefato2`:

```bash
docker compose up -d --wait
mvn -B -ntp compile exec:java
```

O Docker cria um MySQL local na porta `3307` e executa automaticamente o SQL enviado para a apresentação, incluindo suas tabelas, inserts, função e triggers.

O programa abre uma conexão JDBC, cadastra um cliente, pedido, item e lote na mesma transação, insere uma movimentação, verifica a execução automática do trigger e apresenta um relatório consolidado com uma transação de leitura.

A demonstração pode ser executada várias vezes. Cada cadastro recebe um identificador próprio.

## Consultar o banco

```bash
docker compose exec mysql mysql -utrama_demo -ptrama_demo_local trama_conecta
```

```sql
SHOW TABLES;
SHOW TRIGGERS;
SELECT id, codigo, etapa_atual, situacao FROM lotes ORDER BY id DESC LIMIT 5;
SELECT id, tipo, descricao FROM notificacoes ORDER BY id DESC LIMIT 5;
```

## Conectar ao MySQL existente

O módulo também aceita variáveis de ambiente:

| Variável | Valor padrão local |
|---|---|
| `ARTEFATO2_DB_URL` | `jdbc:mysql://127.0.0.1:3307/trama_conecta?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC` |
| `ARTEFATO2_DB_USER` | `trama_demo` |
| `ARTEFATO2_DB_PASSWORD` | `trama_demo_local` |

As credenciais padrão são somente para a demonstração local. Não utilize essas senhas fora de um ambiente isolado.

## Recriar o banco de demonstração

```bash
docker compose down -v
docker compose up -d --wait
mvn -B -ntp compile exec:java
```

`docker compose down -v` elimina todos os dados do MySQL de demonstração desse módulo.

## Observações

O arquivo SQL enviado pelo usuário foi mantido com seus comentários e conteúdo. Nenhum comentário foi adicionado aos novos códigos.

O banco de produção do Trama Conecta utiliza TiDB Cloud, que não suporta triggers MySQL. Esta demonstração usa MySQL 8.4 local e não altera a aplicação publicada, a instância TiDB ou a branch de implantação.

Para comprovar a execução, apresente a saída de `mvn compile exec:java` e o resultado de `SHOW TRIGGERS`.
