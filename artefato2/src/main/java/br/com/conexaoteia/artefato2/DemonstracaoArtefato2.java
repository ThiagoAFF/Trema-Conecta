package br.com.conexaoteia.artefato2;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

public final class DemonstracaoArtefato2 {
    private DemonstracaoArtefato2() {}

    public static void main(String[] args) throws SQLException {
        ConexaoBanco banco = new ConexaoBanco();
        banco.testarConexao();
        System.out.println("Conexao JDBC: OK");

        long empresaId = buscarEmpresaExemplo(banco);
        TransacoesArtefato2 transacoes = new TransacoesArtefato2(banco);

        TransacoesArtefato2.Cadastro cadastro = transacoes.cadastrarClientePedidoELote(empresaId);
        System.out.println("Transacao de cadastro: OK");
        System.out.println("Cliente ID: " + cadastro.clienteId());
        System.out.println("Pedido: " + cadastro.codigoPedido());
        System.out.println("Lote: " + cadastro.codigoLote());

        TransacoesArtefato2.ResultadoTrigger trigger = transacoes.demonstrarTrigger(cadastro);
        System.out.println("Trigger: OK");
        System.out.println("Etapa do lote: " + trigger.etapaAtual());
        System.out.println("Situacao do lote: " + trigger.situacao());
        System.out.println("Notificacao: " + trigger.tipoNotificacao());

        TransacoesArtefato2.Relatorio relatorio = transacoes.gerarRelatorio(empresaId);
        System.out.println("Transacao de relatorio: OK");
        System.out.println("Clientes: " + relatorio.clientes());
        System.out.println("Pedidos: " + relatorio.pedidos());
        System.out.println("Lotes: " + relatorio.lotes());
        System.out.println("Movimentacoes: " + relatorio.movimentacoes());
        System.out.println("Pecas aprovadas: " + relatorio.aprovadas());
        System.out.println("Pecas com defeito: " + relatorio.defeitos());
    }

    private static long buscarEmpresaExemplo(ConexaoBanco banco) throws SQLException {
        try (Connection conexao = banco.abrirConexao();
             PreparedStatement comando = conexao.prepareStatement(
                     "SELECT id FROM empresas WHERE cnpj = ? LIMIT 1")) {
            comando.setString(1, "12345678000195");
            try (ResultSet resultado = comando.executeQuery()) {
                if (!resultado.next()) {
                    throw new SQLException("Empresa de exemplo ausente. Importe o SQL antes de executar");
                }
                return resultado.getLong(1);
            }
        }
    }
}
