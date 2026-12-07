package br.com.conexaoteia.artefato2;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

public final class TransacoesArtefato2 {
    private final ConexaoBanco banco;

    public record Cadastro(long empresaId, long clienteId, long pedidoId, long loteId, String codigoPedido, String codigoLote) {}
    public record ResultadoTrigger(String etapaAtual, String situacao, String tipoNotificacao) {}
    public record Relatorio(long clientes, long pedidos, long lotes, long movimentacoes, long aprovadas, long defeitos) {}

    public TransacoesArtefato2(ConexaoBanco banco) {
        this.banco = banco;
    }

    public Cadastro cadastrarClientePedidoELote(long empresaId) throws SQLException {
        String sufixo = UUID.randomUUID().toString().substring(0, 8).toUpperCase();
        String codigoPedido = "PED-ACAD-" + sufixo;
        String codigoLote = "LOT-ACAD-" + sufixo;
        LocalDate hoje = LocalDate.now();

        try (Connection conexao = banco.abrirConexao()) {
            conexao.setAutoCommit(false);
            try {
                long clienteId;
                try (PreparedStatement comando = conexao.prepareStatement(
                        "INSERT INTO clientes (nome, telefone, email, empresa_id, cidade, estado) VALUES (?, ?, ?, ?, ?, ?)",
                        Statement.RETURN_GENERATED_KEYS)) {
                    comando.setString(1, "Cliente Academico " + sufixo);
                    comando.setString(2, "81999990000");
                    comando.setString(3, "cliente-" + sufixo.toLowerCase() + "@example.invalid");
                    comando.setLong(4, empresaId);
                    comando.setString(5, "Caruaru");
                    comando.setString(6, "PE");
                    comando.executeUpdate();
                    clienteId = chaveGerada(comando);
                }

                long pedidoId;
                try (PreparedStatement comando = conexao.prepareStatement(
                        "INSERT INTO pedidos (codigo, empresa_id, cliente_id, data_criacao, prazo_entrega, status, data_recebimento, situacao_web) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                        Statement.RETURN_GENERATED_KEYS)) {
                    comando.setString(1, codigoPedido);
                    comando.setLong(2, empresaId);
                    comando.setLong(3, clienteId);
                    comando.setTimestamp(4, Timestamp.valueOf(LocalDateTime.now()));
                    comando.setDate(5, Date.valueOf(hoje.plusDays(20)));
                    comando.setString(6, "ABERTO");
                    comando.setDate(7, Date.valueOf(hoje));
                    comando.setString(8, "em_producao");
                    comando.executeUpdate();
                    pedidoId = chaveGerada(comando);
                }

                try (PreparedStatement comando = conexao.prepareStatement(
                        "INSERT INTO pedido_itens (pedido_id, descricao, quantidade) VALUES (?, ?, ?)")) {
                    comando.setLong(1, pedidoId);
                    comando.setString(2, "Camisetas de algodao");
                    comando.setInt(3, 100);
                    comando.executeUpdate();
                }

                long loteId;
                try (PreparedStatement comando = conexao.prepareStatement(
                        "INSERT INTO lotes (codigo, empresa_id, pedido_id, quantidade_pecas, etapa_atual, data_inicio, previsao_conclusao, situacao) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                        Statement.RETURN_GENERATED_KEYS)) {
                    comando.setString(1, codigoLote);
                    comando.setLong(2, empresaId);
                    comando.setLong(3, pedidoId);
                    comando.setInt(4, 100);
                    comando.setString(5, "corte");
                    comando.setDate(6, Date.valueOf(hoje));
                    comando.setDate(7, Date.valueOf(hoje.plusDays(15)));
                    comando.setString(8, "ativo");
                    comando.executeUpdate();
                    loteId = chaveGerada(comando);
                }

                conexao.commit();
                return new Cadastro(empresaId, clienteId, pedidoId, loteId, codigoPedido, codigoLote);
            } catch (SQLException | RuntimeException erro) {
                conexao.rollback();
                throw erro;
            }
        }
    }

    public ResultadoTrigger demonstrarTrigger(Cadastro cadastro) throws SQLException {
        try (Connection conexao = banco.abrirConexao()) {
            conexao.setAutoCommit(false);
            try {
                try (PreparedStatement comando = conexao.prepareStatement(
                        "INSERT INTO movimentacoes (empresa_id, lote_id, etapa, responsavel, data_hora, aprovadas, defeitos, observacoes) VALUES (?, ?, ?, ?, ?, ?, ?, ?)")) {
                    comando.setLong(1, cadastro.empresaId());
                    comando.setLong(2, cadastro.loteId());
                    comando.setString(3, "costura");
                    comando.setString(4, "Professor");
                    comando.setTimestamp(5, Timestamp.valueOf(LocalDateTime.now()));
                    comando.setInt(6, 98);
                    comando.setInt(7, 2);
                    comando.setString(8, "Demonstracao do trigger");
                    comando.executeUpdate();
                }

                String etapa;
                String situacao;
                try (PreparedStatement comando = conexao.prepareStatement(
                        "SELECT etapa_atual, situacao FROM lotes WHERE id = ?")) {
                    comando.setLong(1, cadastro.loteId());
                    try (ResultSet resultado = comando.executeQuery()) {
                        if (!resultado.next()) {
                            throw new SQLException("Lote nao encontrado apos a movimentacao");
                        }
                        etapa = resultado.getString(1);
                        situacao = resultado.getString(2);
                    }
                }

                String tipo;
                try (PreparedStatement comando = conexao.prepareStatement(
                        "SELECT tipo FROM notificacoes WHERE empresa_id = ? AND lote_id = ? ORDER BY id DESC LIMIT 1")) {
                    comando.setLong(1, cadastro.empresaId());
                    comando.setLong(2, cadastro.loteId());
                    try (ResultSet resultado = comando.executeQuery()) {
                        tipo = resultado.next() ? resultado.getString(1) : null;
                    }
                }

                if (!"costura".equals(etapa) || !"ativo".equals(situacao) || !"mudancaEtapa".equals(tipo)) {
                    throw new SQLException("O trigger nao atualizou corretamente o lote e a notificacao");
                }

                conexao.commit();
                return new ResultadoTrigger(etapa, situacao, tipo);
            } catch (SQLException | RuntimeException erro) {
                conexao.rollback();
                throw erro;
            }
        }
    }

    public Relatorio gerarRelatorio(long empresaId) throws SQLException {
        try (Connection conexao = banco.abrirConexao()) {
            conexao.setReadOnly(true);
            conexao.setTransactionIsolation(Connection.TRANSACTION_REPEATABLE_READ);
            conexao.setAutoCommit(false);
            try (PreparedStatement comando = conexao.prepareStatement(
                    "SELECT (SELECT COUNT(*) FROM clientes WHERE empresa_id = ?), " +
                    "(SELECT COUNT(*) FROM pedidos WHERE empresa_id = ?), " +
                    "(SELECT COUNT(*) FROM lotes WHERE empresa_id = ?), " +
                    "(SELECT COUNT(*) FROM movimentacoes WHERE empresa_id = ?), " +
                    "(SELECT COALESCE(SUM(aprovadas), 0) FROM movimentacoes WHERE empresa_id = ?), " +
                    "(SELECT COALESCE(SUM(defeitos), 0) FROM movimentacoes WHERE empresa_id = ?)")) {
                for (int i = 1; i <= 6; i++) {
                    comando.setLong(i, empresaId);
                }
                try (ResultSet resultado = comando.executeQuery()) {
                    if (!resultado.next()) {
                        throw new SQLException("Relatorio vazio");
                    }
                    Relatorio relatorio = new Relatorio(
                            resultado.getLong(1),
                            resultado.getLong(2),
                            resultado.getLong(3),
                            resultado.getLong(4),
                            resultado.getLong(5),
                            resultado.getLong(6));
                    conexao.commit();
                    return relatorio;
                }
            } catch (SQLException | RuntimeException erro) {
                conexao.rollback();
                throw erro;
            }
        }
    }

    private static long chaveGerada(PreparedStatement comando) throws SQLException {
        try (ResultSet resultado = comando.getGeneratedKeys()) {
            if (!resultado.next()) {
                throw new SQLException("ID nao retornado pelo MySQL");
            }
            return resultado.getLong(1);
        }
    }
}
