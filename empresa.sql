-- ============================================
-- EXERCÍCIO: VIEWS, FUNCTIONS E PROCEDURES
-- ============================================

CREATE DATABASE IF NOT EXISTS loja_vendas;
USE loja_vendas;

-- ============================================
-- 1. CRIAÇÃO DAS TABELAS
-- ============================================

DROP TABLE IF EXISTS vendas;
DROP TABLE IF EXISTS produtos;
DROP TABLE IF EXISTS clientes;

CREATE TABLE clientes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    cidade VARCHAR(100)
);

CREATE TABLE produtos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    categoria VARCHAR(50),
    preco DECIMAL(10,2) NOT NULL,
    estoque INT NOT NULL DEFAULT 0
);

CREATE TABLE vendas (
    id INT AUTO_INCREMENT PRIMARY KEY,
    cliente_id INT NOT NULL,
    data_venda DATE NOT NULL,
    valor_total DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (cliente_id) REFERENCES clientes(id)
);

-- ============================================
-- 2. INSERÇÃO DOS DADOS
-- ============================================

INSERT INTO clientes (nome, cidade) VALUES
('Ana Souza', 'São Paulo'),
('Bruno Lima', 'Campinas'),
('Carla Mendes', 'Santos'),
('Diego Alves', 'São Paulo'),
('Elaine Costa', 'Guarulhos');

INSERT INTO produtos (nome, categoria, preco, estoque) VALUES
('Notebook Dell', 'Informática', 3200.00, 5),
('Mouse Gamer', 'Informática', 89.90, 20),
('Teclado Mecânico', 'Informática', 250.00, 0),
('Cadeira Gamer', 'Móveis', 899.00, 3),
('Monitor 24"', 'Informática', 750.00, 12),
('Fone Bluetooth', 'Acessórios', 199.90, 8),
('Webcam HD', 'Acessórios', 150.00, 15),
('SSD 500GB', 'Informática', 320.00, 0);

INSERT INTO vendas (cliente_id, data_venda, valor_total) VALUES
(1, '2026-01-05', 3200.00),
(1, '2026-02-10', 89.90),
(2, '2026-01-15', 899.00),
(2, '2026-03-01', 750.00),
(3, '2026-02-20', 199.90),
(3, '2026-03-10', 150.00),
(4, '2026-01-25', 320.00),
(4, '2026-04-02', 250.00),
(5, '2026-02-05', 50.00),
(5, '2026-04-15', 1500.00);

-- ============================================
-- 3. VIEWS
-- ============================================

CREATE OR REPLACE VIEW vw_vendas_clientes AS
SELECT
    c.nome AS nome_cliente,
    v.data_venda,
    v.valor_total
FROM vendas v
JOIN clientes c ON c.id = v.cliente_id;

CREATE OR REPLACE VIEW vw_produtos_estoque AS
SELECT
    p.nome AS nome_produto,
    p.categoria,
    p.preco,
    p.estoque,
    CASE
        WHEN p.estoque > 10 THEN 'Estoque normal'
        WHEN p.estoque BETWEEN 1 AND 10 THEN 'Estoque baixo'
        WHEN p.estoque = 0 THEN 'Sem estoque'
    END AS situacao_estoque
FROM produtos p;

-- ============================================
-- 4. FUNCTIONS
-- ============================================

DELIMITER $$

CREATE FUNCTION fn_desconto(
    p_valor DECIMAL(10,2),
    p_percentual DECIMAL(5,2)
) RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    RETURN p_valor - (p_valor * (p_percentual / 100));
END$$

CREATE FUNCTION fn_classificar_venda(
    p_valor DECIMAL(10,2)
) RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
    DECLARE v_classificacao VARCHAR(20);

    IF p_valor <= 100 THEN
        SET v_classificacao = 'Venda pequena';
    ELSEIF p_valor <= 500 THEN
        SET v_classificacao = 'Venda média';
    ELSE
        SET v_classificacao = 'Venda grande';
    END IF;

    RETURN v_classificacao;
END$$

DELIMITER ;

-- ============================================
-- 5. PROCEDURES
-- ============================================

DELIMITER $$

CREATE PROCEDURE sp_consultar_vendas_cliente(
    IN p_cliente_id INT
)
BEGIN
    SELECT
        c.nome AS cliente,
        v.id AS venda_id,
        v.data_venda,
        v.valor_total
    FROM vendas v
    JOIN clientes c ON c.id = v.cliente_id
    WHERE v.cliente_id = p_cliente_id
    ORDER BY v.data_venda;
END$$

CREATE PROCEDURE sp_atualizar_estoque(
    IN p_produto_id INT,
    IN p_quantidade_vendida INT
)
BEGIN
    DECLARE v_estoque_atual INT;

    SELECT estoque INTO v_estoque_atual
    FROM produtos
    WHERE id = p_produto_id;

    IF v_estoque_atual IS NULL THEN
        SELECT 'Erro: produto não encontrado.' AS mensagem;
    ELSEIF p_quantidade_vendida > v_estoque_atual THEN
        SELECT CONCAT('Erro: estoque insuficiente. Disponível: ', v_estoque_atual) AS mensagem;
    ELSE
        UPDATE produtos
        SET estoque = estoque - p_quantidade_vendida
        WHERE id = p_produto_id;

        SELECT 'Estoque atualizado com sucesso.' AS mensagem;
    END IF;
END$$

DELIMITER ;

-- ============================================
-- 6. INTEGRAÇÃO DOS RECURSOS
-- (View + Function + Agregação)
-- ============================================

SELECT
    vc.nome_cliente AS nome,
    COUNT(*) AS quantidade_vendas,
    SUM(vc.valor_total) AS total_vendido,
    fn_classificar_venda(SUM(vc.valor_total)) AS classificacao
FROM vw_vendas_clientes vc
GROUP BY vc.nome_cliente;

-- ============================================
-- 7. DESAFIO FINAL: sp_relatorio_cliente
-- ============================================

DELIMITER $$

CREATE PROCEDURE sp_relatorio_cliente(
    IN p_cliente_id INT
)
BEGIN
    DECLARE v_qtd INT;
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_media DECIMAL(10,2);
    DECLARE v_classificacao VARCHAR(20);
    DECLARE v_nome VARCHAR(100);

    SELECT nome INTO v_nome FROM clientes WHERE id = p_cliente_id;

    SELECT COUNT(*), IFNULL(SUM(valor_total),0), IFNULL(AVG(valor_total),0)
    INTO v_qtd, v_total, v_media
    FROM vendas
    WHERE cliente_id = p_cliente_id;

    IF v_total <= 500 THEN
        SET v_classificacao = 'Cliente ocasional';
    ELSEIF v_total <= 2000 THEN
        SET v_classificacao = 'Cliente frequente';
    ELSE
        SET v_classificacao = 'Cliente premium';
    END IF;

    SELECT
        v_nome AS nome_cliente,
        v_qtd AS quantidade_compras,
        v_total AS valor_total_comprado,
        v_media AS valor_medio_compras,
        v_classificacao AS classificacao_cliente;
END$$

DELIMITER ;

-- ============================================
-- 8. TESTES DOS RECURSOS
-- ============================================

-- Testar Views
SELECT * FROM vw_vendas_clientes;
SELECT * FROM vw_produtos_estoque;

-- Testar Functions
SELECT fn_desconto(500, 10) AS valor_com_desconto;      -- 450.00
SELECT fn_classificar_venda(80)  AS classificacao;      -- Venda pequena
SELECT fn_classificar_venda(300) AS classificacao;      -- Venda média
SELECT fn_classificar_venda(700) AS classificacao;      -- Venda grande

-- Testar Procedures
CALL sp_consultar_vendas_cliente(1);
CALL sp_atualizar_estoque(1, 2);   -- venda válida
CALL sp_atualizar_estoque(3, 5);   -- deve dar erro (estoque = 0)
CALL sp_relatorio_cliente(1);
CALL sp_relatorio_cliente(5);
