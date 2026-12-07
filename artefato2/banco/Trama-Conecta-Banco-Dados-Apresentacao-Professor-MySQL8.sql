CREATE DATABASE IF NOT EXISTS trama_conecta
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE trama_conecta;

-- Tabelas

CREATE TABLE empresas (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(150) NOT NULL,
    cnpj VARCHAR(18) NOT NULL,
    email VARCHAR(150),
    telefone VARCHAR(20),
    cidade VARCHAR(120),
    estado VARCHAR(2),
    responsavel VARCHAR(120),
    CONSTRAINT uk_empresas_cnpj UNIQUE (cnpj)
);

CREATE TABLE perfis (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(30) NOT NULL UNIQUE
);

-- senha_hash: valor gerado por BCrypt pela aplicacao, nunca senha pura.
CREATE TABLE usuarios (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    senha_hash VARCHAR(255) NOT NULL,
    empresa_id BIGINT NOT NULL,
    perfil_id BIGINT NOT NULL,
    telefone VARCHAR(20),
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_usuarios_empresa FOREIGN KEY (empresa_id)
        REFERENCES empresas(id),
    CONSTRAINT fk_usuarios_perfil FOREIGN KEY (perfil_id)
        REFERENCES perfis(id)
);

CREATE TABLE clientes (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(120) NOT NULL,
    telefone VARCHAR(20),
    email VARCHAR(150),
    empresa_id BIGINT NOT NULL,
    documento VARCHAR(18),
    cidade VARCHAR(120),
    estado VARCHAR(2),
    observacoes VARCHAR(1000),
    CONSTRAINT fk_clientes_empresa FOREIGN KEY (empresa_id)
        REFERENCES empresas(id)
);

CREATE TABLE etapas_producao (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(120) NOT NULL,
    ordem INT NOT NULL,
    empresa_id BIGINT NOT NULL,
    CONSTRAINT fk_etapas_producao_empresa FOREIGN KEY (empresa_id)
        REFERENCES empresas(id),
    CONSTRAINT uk_etapas_producao_empresa_ordem UNIQUE (empresa_id, ordem)
);

CREATE TABLE pedidos (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(36) NOT NULL UNIQUE,
    empresa_id BIGINT NOT NULL,
    cliente_id BIGINT NOT NULL,
    data_criacao DATETIME(6) NOT NULL,
    prazo_entrega DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ABERTO',
    observacoes VARCHAR(1000),
    data_recebimento DATE,
    situacao_web VARCHAR(20),
    CONSTRAINT fk_pedidos_empresa FOREIGN KEY (empresa_id)
        REFERENCES empresas(id),
    CONSTRAINT fk_pedidos_cliente FOREIGN KEY (cliente_id)
        REFERENCES clientes(id),
    CONSTRAINT ck_pedidos_status CHECK (status IN ('ABERTO', 'ENTREGUE', 'CANCELADO')),
    INDEX idx_pedidos_empresa_prazo (empresa_id, prazo_entrega),
    INDEX idx_pedidos_empresa_status (empresa_id, status)
);

CREATE TABLE pedido_itens (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    pedido_id BIGINT NOT NULL,
    descricao VARCHAR(180) NOT NULL,
    quantidade INT NOT NULL,
    CONSTRAINT fk_pedido_itens_pedido FOREIGN KEY (pedido_id)
        REFERENCES pedidos(id) ON DELETE CASCADE,
    CONSTRAINT ck_pedido_itens_quantidade CHECK (quantidade > 0)
);

CREATE TABLE empresa_preferencias (
    empresa_id BIGINT PRIMARY KEY,
    mudanca_etapa BOOLEAN NOT NULL DEFAULT TRUE,
    lote_concluido BOOLEAN NOT NULL DEFAULT TRUE,
    prazo_proximo BOOLEAN NOT NULL DEFAULT TRUE,
    atraso BOOLEAN NOT NULL DEFAULT TRUE,
    nova_movimentacao BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_preferencias_empresa FOREIGN KEY (empresa_id)
        REFERENCES empresas(id)
);

CREATE TABLE lotes (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(36) NOT NULL UNIQUE,
    empresa_id BIGINT NOT NULL,
    pedido_id BIGINT NOT NULL,
    quantidade_pecas INT NOT NULL,
    etapa_atual VARCHAR(30) NOT NULL,
    data_inicio DATE NOT NULL,
    previsao_conclusao DATE NOT NULL,
    situacao VARCHAR(20) NOT NULL,
    data_conclusao DATE,
    CONSTRAINT fk_lotes_empresa FOREIGN KEY (empresa_id)
        REFERENCES empresas(id),
    CONSTRAINT fk_lotes_pedido FOREIGN KEY (pedido_id)
        REFERENCES pedidos(id),
    CONSTRAINT ck_lote_pecas CHECK (quantidade_pecas > 0),
    INDEX idx_lotes_empresa (empresa_id)
);

CREATE TABLE movimentacoes (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    empresa_id BIGINT NOT NULL,
    lote_id BIGINT NOT NULL,
    etapa VARCHAR(30) NOT NULL,
    responsavel VARCHAR(120) NOT NULL,
    data_hora DATETIME(6) NOT NULL,
    aprovadas INT NOT NULL,
    defeitos INT NOT NULL,
    observacoes VARCHAR(1000),
    CONSTRAINT fk_mov_empresa FOREIGN KEY (empresa_id)
        REFERENCES empresas(id),
    CONSTRAINT fk_mov_lote FOREIGN KEY (lote_id)
        REFERENCES lotes(id),
    CONSTRAINT ck_mov_aprovadas CHECK (aprovadas >= 0),
    CONSTRAINT ck_mov_defeitos CHECK (defeitos >= 0),
    INDEX idx_mov_empresa_data (empresa_id, data_hora)
);

CREATE TABLE notificacoes (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    empresa_id BIGINT NOT NULL,
    lote_id BIGINT,
    tipo VARCHAR(30) NOT NULL,
    descricao VARCHAR(500) NOT NULL,
    data_hora DATETIME(6) NOT NULL,
    lida BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_not_empresa FOREIGN KEY (empresa_id)
        REFERENCES empresas(id),
    CONSTRAINT fk_not_lote FOREIGN KEY (lote_id)
        REFERENCES lotes(id),
    INDEX idx_not_empresa_lida (empresa_id, lida)
);


-- Inserts para testes

INSERT INTO perfis (nome) VALUES
    ('ADMINISTRADOR'),
    ('GERENTE'),
    ('FUNCIONARIO');

--
DELIMITER $$

-- Reproduz o algoritmo dos dois digitos verificadores de CNPJ (CnpjValidator.java)
DROP FUNCTION IF EXISTS fn_trama_cnpj_valido$$
CREATE FUNCTION fn_trama_cnpj_valido(p_cnpj VARCHAR(18))
RETURNS TINYINT
DETERMINISTIC
NO SQL
BEGIN
    DECLARE n VARCHAR(18);
    DECLARE i INT DEFAULT 1;
    DECLARE soma INT DEFAULT 0;
    DECLARE d1 INT;
    DECLARE d2 INT;
    IF p_cnpj IS NULL THEN RETURN 0; END IF;
    SET n = REGEXP_REPLACE(p_cnpj, '[^0-9]', '');
    IF CHAR_LENGTH(n) <> 14 OR CHAR_LENGTH(REPLACE(n, SUBSTRING(n, 1, 1), '')) = 0 THEN
        RETURN 0;
    END IF;
    SET i = 1; SET soma = 0;
    WHILE i <= 12 DO
        SET soma = soma + CAST(SUBSTRING(n,i,1) AS UNSIGNED)
            * CAST(SUBSTRING('543298765432',i,1) AS UNSIGNED);
        SET i = i + 1;
    END WHILE;
    SET d1 = IF(MOD(soma,11) < 2, 0, 11 - MOD(soma,11));
    IF d1 <> CAST(SUBSTRING(n,13,1) AS UNSIGNED) THEN RETURN 0; END IF;
    SET i = 1; SET soma = 0;
    WHILE i <= 13 DO
        SET soma = soma + CAST(SUBSTRING(n,i,1) AS UNSIGNED)
            * CAST(SUBSTRING('6543298765432',i,1) AS UNSIGNED);
        SET i = i + 1;
    END WHILE;
    SET d2 = IF(MOD(soma,11) < 2, 0, 11 - MOD(soma,11));
    RETURN IF(d2 = CAST(SUBSTRING(n,14,1) AS UNSIGNED), 1, 0);
END$$

-- EMPRESAS: CNPJ normalizado e validado antes de inserir/alterar.
DROP TRIGGER IF EXISTS trg_empresas_bi_validar$$
CREATE TRIGGER trg_empresas_bi_validar
BEFORE INSERT ON empresas FOR EACH ROW
BEGIN
    IF NEW.nome IS NULL OR TRIM(NEW.nome) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nome da empresa obrigatorio';
    END IF;
    IF fn_trama_cnpj_valido(NEW.cnpj) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CNPJ invalido';
    END IF;
    SET NEW.nome = TRIM(NEW.nome);
    SET NEW.cnpj = REGEXP_REPLACE(NEW.cnpj, '[^0-9]', '');
    IF NEW.email IS NOT NULL THEN SET NEW.email = LOWER(TRIM(NEW.email)); END IF;
END$$

DROP TRIGGER IF EXISTS trg_empresas_bu_validar$$
CREATE TRIGGER trg_empresas_bu_validar
BEFORE UPDATE ON empresas FOR EACH ROW
BEGIN
    IF NEW.nome IS NULL OR TRIM(NEW.nome) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nome da empresa obrigatorio';
    END IF;
    IF fn_trama_cnpj_valido(NEW.cnpj) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CNPJ invalido';
    END IF;
    SET NEW.nome = TRIM(NEW.nome);
    SET NEW.cnpj = REGEXP_REPLACE(NEW.cnpj, '[^0-9]', '');
    IF NEW.email IS NOT NULL THEN SET NEW.email = LOWER(TRIM(NEW.email)); END IF;
END$$

-- USUARIOS: padronizacao de e-mail como no CadastroNormalizer.java.
-- BCrypt e permissoes de administrador continuam EXCLUSIVAMENTE no backend.
DROP TRIGGER IF EXISTS trg_usuarios_bi_email$$
CREATE TRIGGER trg_usuarios_bi_email
BEFORE INSERT ON usuarios FOR EACH ROW
BEGIN
    IF NEW.email IS NULL OR TRIM(NEW.email) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'E-mail de usuario obrigatorio';
    END IF;
    SET NEW.email = LOWER(TRIM(NEW.email));
END$$

DROP TRIGGER IF EXISTS trg_usuarios_bu_email$$
CREATE TRIGGER trg_usuarios_bu_email
BEFORE UPDATE ON usuarios FOR EACH ROW
BEGIN
    IF NEW.email IS NULL OR TRIM(NEW.email) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'E-mail de usuario obrigatorio';
    END IF;
    SET NEW.email = LOWER(TRIM(NEW.email));
END$$

-- PEDIDOS: cliente deve pertencer a empresa; situacao e datas validas.
DROP TRIGGER IF EXISTS trg_pedidos_bi_validar$$
CREATE TRIGGER trg_pedidos_bi_validar
BEFORE INSERT ON pedidos FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM clientes c
                   WHERE c.id = NEW.cliente_id AND c.empresa_id = NEW.empresa_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cliente nao pertence a empresa do pedido';
    END IF;
    IF NEW.data_recebimento IS NOT NULL AND NEW.prazo_entrega < NEW.data_recebimento THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Prazo anterior ao recebimento';
    END IF;
    IF NEW.situacao_web IS NOT NULL
       AND NEW.situacao_web NOT IN ('aguardando','em_producao','concluido','atrasado') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Situacao web do pedido invalida';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_pedidos_bu_validar$$
CREATE TRIGGER trg_pedidos_bu_validar
BEFORE UPDATE ON pedidos FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM clientes c
                   WHERE c.id = NEW.cliente_id AND c.empresa_id = NEW.empresa_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cliente nao pertence a empresa do pedido';
    END IF;
    IF NEW.data_recebimento IS NOT NULL AND NEW.prazo_entrega < NEW.data_recebimento THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Prazo anterior ao recebimento';
    END IF;
    IF NEW.situacao_web IS NOT NULL
       AND NEW.situacao_web NOT IN ('aguardando','em_producao','concluido','atrasado') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Situacao web do pedido invalida';
    END IF;
    IF OLD.status <> 'ABERTO' AND NEW.status <> OLD.status THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido finalizado nao pode mudar de status';
    END IF;
    IF OLD.status = 'ABERTO' AND NEW.status <> 'ABERTO'
       AND NEW.status NOT IN ('ENTREGUE','CANCELADO') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status final do pedido invalido';
    END IF;
END$$

-- LOTES: pedido vinculado a mesma empresa, etapas, situacao e datas.
DROP TRIGGER IF EXISTS trg_lotes_bi_validar$$
CREATE TRIGGER trg_lotes_bi_validar
BEFORE INSERT ON lotes FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pedidos p
                   WHERE p.id = NEW.pedido_id AND p.empresa_id = NEW.empresa_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido nao pertence a empresa do lote';
    END IF;
    IF NEW.quantidade_pecas <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantidade de pecas deve ser positiva';
    END IF;
    IF NEW.etapa_atual NOT IN ('corte','costura','acabamento','expedicao','concluido') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Etapa do lote invalida';
    END IF;
    IF NEW.situacao NOT IN ('ativo','atrasado','concluido') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Situacao do lote invalida';
    END IF;
    IF (NEW.etapa_atual = 'concluido') <> (NEW.situacao = 'concluido') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Etapa e situacao de conclusao inconsistentes';
    END IF;
    IF NEW.previsao_conclusao < NEW.data_inicio THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Previsao anterior ao inicio do lote';
    END IF;
    IF NEW.situacao = 'concluido' AND NEW.data_conclusao IS NULL THEN
        SET NEW.data_conclusao = CURDATE();
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_lotes_bu_validar$$
CREATE TRIGGER trg_lotes_bu_validar
BEFORE UPDATE ON lotes FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pedidos p
                   WHERE p.id = NEW.pedido_id AND p.empresa_id = NEW.empresa_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido nao pertence a empresa do lote';
    END IF;
    IF NEW.quantidade_pecas <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantidade de pecas deve ser positiva';
    END IF;
    IF NEW.etapa_atual NOT IN ('corte','costura','acabamento','expedicao','concluido') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Etapa do lote invalida';
    END IF;
    IF NEW.situacao NOT IN ('ativo','atrasado','concluido') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Situacao do lote invalida';
    END IF;
    IF (NEW.etapa_atual = 'concluido') <> (NEW.situacao = 'concluido') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Etapa e situacao de conclusao inconsistentes';
    END IF;
    IF NEW.previsao_conclusao < NEW.data_inicio THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Previsao anterior ao inicio do lote';
    END IF;
    IF NEW.situacao = 'concluido' AND NEW.data_conclusao IS NULL THEN
        SET NEW.data_conclusao = CURDATE();
    END IF;
END$$

-- MOVIMENTACOES:
DROP TRIGGER IF EXISTS trg_movimentacoes_bi_validar$$
CREATE TRIGGER trg_movimentacoes_bi_validar
BEFORE INSERT ON movimentacoes FOR EACH ROW
BEGIN
    DECLARE v_empresa BIGINT DEFAULT NULL;
    DECLARE v_situacao VARCHAR(20) DEFAULT NULL;
    DECLARE v_total INT DEFAULT NULL;
    SELECT l.empresa_id, l.situacao, l.quantidade_pecas
      INTO v_empresa, v_situacao, v_total
      FROM lotes l WHERE l.id = NEW.lote_id;
    IF v_empresa IS NULL OR v_empresa <> NEW.empresa_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lote nao pertence a empresa da movimentacao';
    END IF;
    IF v_situacao = 'concluido' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lote ja concluido';
    END IF;
    IF NEW.etapa NOT IN ('corte','costura','acabamento','expedicao','concluido') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Etapa de movimentacao invalida';
    END IF;
    IF NEW.aprovadas < 0 OR NEW.defeitos < 0
       OR (CAST(NEW.aprovadas AS SIGNED) + CAST(NEW.defeitos AS SIGNED)) > v_total THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantidade de aprovadas e defeitos invalida';
    END IF;
    IF NEW.responsavel IS NULL OR TRIM(NEW.responsavel) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Responsavel da movimentacao obrigatorio';
    END IF;
END$$

-- AUTOMACAO: avanca etapa do lote e cria notificacao
DROP TRIGGER IF EXISTS trg_movimentacoes_ai_atualizar_lote_notificar$$
CREATE TRIGGER trg_movimentacoes_ai_atualizar_lote_notificar
AFTER INSERT ON movimentacoes FOR EACH ROW
BEGIN
    DECLARE v_anterior VARCHAR(30);
    DECLARE v_codigo VARCHAR(36);
    DECLARE v_tipo VARCHAR(30);
    DECLARE v_emitir TINYINT DEFAULT 0;
    SELECT l.etapa_atual, l.codigo
      INTO v_anterior, v_codigo
      FROM lotes l WHERE l.id = NEW.lote_id;

    UPDATE lotes
       SET etapa_atual = NEW.etapa,
           situacao = CASE
               WHEN NEW.etapa = 'concluido' THEN 'concluido'
               WHEN situacao = 'atrasado' THEN 'ativo'
               ELSE situacao END,
           data_conclusao = CASE WHEN NEW.etapa = 'concluido' THEN CURDATE()
                                 ELSE data_conclusao END
     WHERE id = NEW.lote_id;

    SET v_tipo = CASE
        WHEN NEW.etapa = 'concluido' THEN 'loteConcluido'
        WHEN NEW.etapa <> v_anterior THEN 'mudancaEtapa'
        ELSE 'novaMovimentacao' END;
    -- Valores default de EmpresaPreferencias.java: true, true, false.
    SET v_emitir = IF(v_tipo = 'novaMovimentacao', 0, 1);
    SELECT CASE v_tipo
           WHEN 'loteConcluido' THEN p.lote_concluido
           WHEN 'mudancaEtapa' THEN p.mudanca_etapa
           ELSE p.nova_movimentacao END
      INTO v_emitir
      FROM empresa_preferencias p WHERE p.empresa_id = NEW.empresa_id;

    IF v_emitir = 1 THEN
        INSERT INTO notificacoes(empresa_id, lote_id, tipo, descricao, data_hora, lida)
        VALUES (NEW.empresa_id, NEW.lote_id, v_tipo,
                CONCAT('Lote ',v_codigo,' - ',NEW.etapa,' (',NEW.aprovadas,
                       ' aprovadas, ',NEW.defeitos,' com defeito).'), NOW(6), FALSE);
    END IF;
END$$

-- NOTIFICACOES
DROP TRIGGER IF EXISTS trg_notificacoes_bi_empresa$$
CREATE TRIGGER trg_notificacoes_bi_empresa
BEFORE INSERT ON notificacoes FOR EACH ROW
BEGIN
    IF NEW.lote_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM lotes l WHERE l.id = NEW.lote_id AND l.empresa_id = NEW.empresa_id
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lote da notificacao pertence a outra empresa';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_notificacoes_bu_empresa$$
CREATE TRIGGER trg_notificacoes_bu_empresa
BEFORE UPDATE ON notificacoes FOR EACH ROW
BEGIN
    IF NEW.lote_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM lotes l WHERE l.id = NEW.lote_id AND l.empresa_id = NEW.empresa_id
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lote da notificacao pertence a outra empresa';
    END IF;
END$$

DELIMITER ;

START TRANSACTION;

-- Empresa de teste. Trigger normaliza CNPJ e e-mail.
INSERT INTO empresas (nome, cnpj, email, telefone, cidade, estado, responsavel)
VALUES ('Confeccao Modelo - EXEMPLO ACADEMICO', '12.345.678/0001-95',
        'CONTATO@EXAMPLE.INVALID', '81999990000', 'Caruaru', 'PE', 'Gestor Modelo');
SET @empresa_demo_id = LAST_INSERT_ID();

-- Preferencias de notificacao (default: mudanca de etapa habilitada).
INSERT INTO empresa_preferencias (empresa_id)
VALUES (@empresa_demo_id);

-- Etapas de producao configuradas para esta empresa.
INSERT INTO etapas_producao (nome, ordem, empresa_id) VALUES
('Corte', 1, @empresa_demo_id),
('Costura', 2, @empresa_demo_id),
('Acabamento', 3, @empresa_demo_id),
('Expedicao', 4, @empresa_demo_id);

-- Cliente da empresa
INSERT INTO clientes
(nome, telefone, email, empresa_id, documento, cidade, estado, observacoes)
VALUES ('Loja Modelo - EXEMPLO', '81988880000', 'loja@example.invalid',
        @empresa_demo_id, 'DOC-DEMO-0001', 'Toritama', 'PE',
        'Cliente ficticio para apresentacao');
SET @cliente_demo_id = LAST_INSERT_ID();

-- Pedido e item
INSERT INTO pedidos
(codigo, empresa_id, cliente_id, data_criacao, prazo_entrega, status,
 observacoes, data_recebimento, situacao_web)
VALUES ('PED-AULA-0001', @empresa_demo_id, @cliente_demo_id, NOW(6),
        DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ABERTO',
        'Pedido usado na demonstracao', CURDATE(), 'em_producao');
SET @pedido_demo_id = LAST_INSERT_ID();

INSERT INTO pedido_itens (pedido_id, descricao, quantidade)
VALUES (@pedido_demo_id, 'Camisetas de algodao', 100);

-- Lote inicia em 'corte'.
INSERT INTO lotes
(codigo, empresa_id, pedido_id, quantidade_pecas, etapa_atual,
 data_inicio, previsao_conclusao, situacao)
VALUES ('LOT-AULA-0001', @empresa_demo_id, @pedido_demo_id, 100, 'corte',
        CURDATE(), DATE_ADD(CURDATE(), INTERVAL 15 DAY), 'ativo');
SET @lote_demo_id = LAST_INSERT_ID();


INSERT INTO movimentacoes
(empresa_id, lote_id, etapa, responsavel, data_hora,
 aprovadas, defeitos, observacoes)
VALUES (@empresa_demo_id, @lote_demo_id, 'costura', 'Operador Modelo', NOW(6),
        97, 3, 'Conferencia apos a costura');

COMMIT;

-- Consultas
SHOW TABLES;
SHOW TRIGGERS FROM trama_conecta;
SHOW FUNCTION STATUS WHERE Db = 'trama_conecta';

-- Listar empresas, clientes e pedidos cadastrados.
SELECT id, nome, cnpj, email FROM empresas;
SELECT id, nome, empresa_id FROM clientes;
SELECT id, codigo, cliente_id, status FROM pedidos;

-- Confirmar que a trigger atualizou o lote.
SELECT id, codigo, etapa_atual, situacao FROM lotes;

-- Confirmar que a trigger gerou a notificacao.
SELECT id, lote_id, tipo, descricao, data_hora
FROM notificacoes ORDER BY id DESC;

-- Exemplo de consulta JOIN com as principais entidades.
SELECT e.nome AS empresa,
       c.nome AS cliente,
       p.codigo AS pedido,
       l.codigo AS lote,
       l.etapa_atual AS etapa_atual,
       l.situacao AS situacao
FROM empresas e
JOIN clientes c ON c.empresa_id = e.id
JOIN pedidos p ON p.cliente_id = c.id AND p.empresa_id = e.id
JOIN lotes l ON l.pedido_id = p.id AND l.empresa_id = e.id
ORDER BY l.id;