-- Package para geração do balancete e consulta do saldo atual.
--
-- Exemplo de execução da procedure:
--   VAR rc REFCURSOR;
--   EXEC pck_contabilidade.saldo_atual(1, DATE '2026-01-31', :rc);
--   PRINT rc;
--
-- Exemplo de execução da função:
--   SELECT pck_contabilidade.f_saldo_atual(
--              1,
--              DATE '2026-01-31',
--              '1100000000000'
--          ) AS saldo_atual
--     FROM dual;

CREATE OR REPLACE PACKAGE pck_contabilidade AS
    PROCEDURE saldo_atual (
        p_empresa  IN  saldo_contabil.empresa%TYPE,
        p_database IN  saldo_contabil.database%TYPE,
        p_result   OUT SYS_REFCURSOR
    );

    FUNCTION f_saldo_atual (
        p_empresa  IN saldo_contabil.empresa%TYPE,
        p_database IN saldo_contabil.database%TYPE,
        p_conta    IN saldo_contabil.conta%TYPE
    ) RETURN NUMBER;
END pck_contabilidade;
/

CREATE OR REPLACE PACKAGE BODY pck_contabilidade AS

    PROCEDURE saldo_atual (
        p_empresa  IN  saldo_contabil.empresa%TYPE,
        p_database IN  saldo_contabil.database%TYPE,
        p_result   OUT SYS_REFCURSOR
    )
    AS
    BEGIN
        OPEN p_result FOR
            SELECT s.empresa,
                   s.database,
                   s.conta,
                   NVL(s.saldo_anterior, 0) AS saldo_anterior,
                   NVL(s.debito, 0)         AS debito,
                   NVL(s.credito, 0)        AS credito,
                   CASE
                       WHEN SUBSTR(s.conta, 1, 1) IN ('1', '2', '3', '8') THEN
                           NVL(s.saldo_anterior, 0)
                           + NVL(s.debito, 0)
                           - NVL(s.credito, 0)
                       ELSE
                           NVL(s.saldo_anterior, 0)
                           - NVL(s.debito, 0)
                           + NVL(s.credito, 0)
                   END AS saldo_atual
              FROM saldo_contabil s
             WHERE (p_empresa IS NULL OR s.empresa = p_empresa)
               AND (p_database IS NULL OR s.database = p_database)
             ORDER BY s.empresa, s.database, s.conta;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(
                -20001,
                'Erro não tratado na procedure PCK_CONTABILIDADE.SALDO_ATUAL: '
                || SQLERRM
                || ' | Localização: '
                || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE
            );
    END saldo_atual;

    FUNCTION f_saldo_atual (
        p_empresa  IN saldo_contabil.empresa%TYPE,
        p_database IN saldo_contabil.database%TYPE,
        p_conta    IN saldo_contabil.conta%TYPE
    ) RETURN NUMBER
    AS
        l_saldo_atual NUMBER;
    BEGIN
        SELECT NVL(
                   SUM(
                       CASE
                           WHEN SUBSTR(s.conta, 1, 1) IN ('1', '2', '3', '8') THEN
                               NVL(s.saldo_anterior, 0)
                               + NVL(s.debito, 0)
                               - NVL(s.credito, 0)
                           ELSE
                               NVL(s.saldo_anterior, 0)
                               - NVL(s.debito, 0)
                               + NVL(s.credito, 0)
                       END
                   ),
                   0
               )
          INTO l_saldo_atual
          FROM saldo_contabil s
         WHERE s.empresa = p_empresa
           AND s.database = p_database
           AND s.conta = p_conta;

        RETURN l_saldo_atual;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(
                -20002,
                'Erro não tratado na função PCK_CONTABILIDADE.F_SALDO_ATUAL: '
                || SQLERRM
                || ' | Localização: '
                || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE
            );
    END f_saldo_atual;

END pck_contabilidade;
/
