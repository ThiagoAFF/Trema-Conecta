package br.com.conexaoteia.artefato2;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

public final class ConexaoBanco {
    private final String url;
    private final String usuario;
    private final String senha;

    public ConexaoBanco() {
        this.url = configuracao("ARTEFATO2_DB_URL", "jdbc:mysql://127.0.0.1:3307/trama_conecta?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC");
        this.usuario = configuracao("ARTEFATO2_DB_USER", "trama_demo");
        this.senha = configuracao("ARTEFATO2_DB_PASSWORD", "trama_demo_local");
    }

    private static String configuracao(String chave, String padrao) {
        String valor = System.getenv(chave);
        return valor == null || valor.isBlank() ? padrao : valor;
    }

    public Connection abrirConexao() throws SQLException {
        return DriverManager.getConnection(url, usuario, senha);
    }

    public void testarConexao() throws SQLException {
        try (Connection conexao = abrirConexao();
             PreparedStatement comando = conexao.prepareStatement("SELECT 1");
             ResultSet resultado = comando.executeQuery()) {
            if (!resultado.next() || resultado.getInt(1) != 1) {
                throw new SQLException("O banco nao respondeu ao teste de conexao");
            }
        }
    }
}
