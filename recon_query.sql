WITH
  bank_data AS (
    SELECT 
      a.reference_date,
      a.country,
      a.operation AS operacao,
      class.recon_class,
      class.chargeback,
      SUM(a.amount) AS amount
    FROM
      `ebanx-data-finance-prd.cashflow.ssot_cashflow` AS a
    LEFT JOIN
      `ebanx-data-finance-prd.finance_reconciliation.cashflow_recon_classification_snapshot` AS class
    ON
      COALESCE(a.account_description, 'null')=COALESCE(class.account_description, 'null')
      AND COALESCE(a.normalized_description, 'null')=COALESCE(class.normalized_description, 'null')
      AND COALESCE(a.description, 'null')=COALESCE(class.description, 'null')
      AND COALESCE(a.account, 'null')=COALESCE(class.account, 'null')
      AND COALESCE(a.class_1, 'null')=COALESCE(class.class_1, 'null')
      AND COALESCE(a.country, 'null')=COALESCE(class.country, 'null')
      AND COALESCE(a.company, 'null')=COALESCE(class.company, 'null')
      AND COALESCE(a.operation, 'null')=COALESCE(class.operation, 'null')      
    WHERE
      a.account_type = 'operational'
      AND class.recon_class IS NOT NULL
      AND class.dbt_valid_to IS NULL
      AND class.recon_class != 'others'
      AND DATE(a.reference_date) >= '2025-01-01'
    GROUP BY ALL
  ),
    ---- Valdinei: CTE de câmbio USD seguindo padrão EBANX (fx_avg_month / fx_avg_last_month)  
    fx_rates AS (  
    SELECT  
      from_country,  
      to_currency,  
      start_date,  
      end_date,  
      fx_avg_month,  
      fx_avg_last_month,  
      is_ccl  
    FROM `ebanx-data-core-prd.gold.ssot_daily_fx_rates_usd`  
    WHERE from_currency = 'USD'  
      AND from_country IS NOT NULL  
  ), 
  consolidated_data AS (
    SELECT
      cl.file_date,
      cl.country,
      cl.operacao,
      cl.provider,
      cl.e_liq_date,
      cl.acquirer_name,
      SUM(cl.tpv_gross) AS tpv_gross,
      SUM(cl.payment_ca) AS payment_ca,
      SUM(cl.payment_fee) AS payment_fee,
      SUM(cl.payment_antecipation_fee) AS payment_antecipation_fee,
      SUM(cl.payment_ca_fee) AS payment_ca_fee,
      SUM(cl.payment_iva) AS payment_iva,
      SUM(cl.payment_antecipation_iva) AS payment_antecipation_iva,
      SUM(cl.payment_ret_iva) AS payment_ret_iva,
      SUM(cl.payment_perc_iva) AS payment_perc_iva,
      SUM(cl.payment_ret_ganancia) AS payment_ret_ganancia,
      SUM(cl.payment_ret_iibb) AS payment_ret_iibb,
      SUM(cl.payment_sirtac) AS payment_sirtac,
      SUM(cl.payment_impuesto_sobre_creditos_y_debitos) AS payment_impuesto_sobre_creditos_y_debitos,
      SUM(cl.payment_rete_fuente) AS payment_rete_fuente,
      SUM(cl.payment_rete_ica) AS payment_rete_ica,
      SUM(cl.payment_igv) AS payment_igv,
      SUM(cl.payment_itbms) AS payment_itbms,
      SUM(cl.payment_transfer_fee) AS payment_transfer_fee,
      SUM(cl.installment_bbva) AS installment_bbva,
      SUM(cl.installment_citibanamex) AS installment_citibanamex,
      SUM(cl.installment_nubank) AS installment_nubank,
      SUM(cl.installment_mi_stori) AS installment_mi_stori,
      SUM(cl.refund_gross) AS refund_gross,
      SUM(cl.refund_rev_fee) AS refund_rev_fee,
      SUM(cl.refund_rev_antecipation_fee) AS refund_rev_antecipation_fee,
      SUM(cl.refund_rev_fee_fixo) AS refund_rev_fee_fixo,
      SUM(cl.refund_rev_iva) AS refund_rev_iva,
      SUM(cl.refund_rev_antecipation_iva) AS refund_rev_antecipation_iva,
      SUM(cl.refund_rev_iva_fixo) AS refund_rev_iva_fixo,
      SUM(cl.refund_rev_ret_iva) AS refund_rev_ret_iva,
      SUM(cl.refund_rev_perc_iva) AS refund_rev_perc_iva,
      SUM(cl.refund_rev_ret_ganancia) AS refund_rev_ret_ganancia,
      SUM(cl.refund_rev_ret_iibb) AS refund_rev_ret_iibb,
      SUM(cl.refund_rev_sirtac) AS refund_rev_sirtac,
      SUM(cl.refund_rev_impuesto_sobre_creditos_y_debitos) AS refund_rev_impuesto_sobre_creditos_y_debitos,
      SUM(cl.refund_rev_rete_fuente) AS refund_rev_rete_fuente,
      SUM(cl.refund_rev_rete_ica) AS refund_rev_rete_ica,
      SUM(cl.refund_rev_igv) AS refund_rev_igv,
      SUM(cl.refund_rev_itbms) AS refund_rev_itbms,
      SUM(cl.chargeback_gross) AS chargeback_gross,
      SUM(cl.chargeback_rev_fee) AS chargeback_rev_fee,
      SUM(cl.chargeback_rev_iva) AS chargeback_rev_iva,
      SUM(cl.chargeback_rev_ret_iva) AS chargeback_rev_ret_iva,
      SUM(cl.chargeback_rev_perc_iva) AS chargeback_rev_perc_iva,
      SUM(cl.chargeback_rev_ret_ganancia) AS chargeback_rev_ret_ganancia,
      SUM(cl.chargeback_rev_ret_iibb) AS chargeback_rev_ret_iibb,
      SUM(cl.chargeback_rev_sirtac) AS chargeback_rev_sirtac,
      SUM(cl.chargeback_rev_impuesto_sobre_creditos_y_debitos) AS chargeback_rev_impuesto_sobre_creditos_y_debitos,
      SUM(cl.chargeback_rev_rete_fuente) AS chargeback_rev_rete_fuente,
      SUM(cl.chargeback_rev_rete_ica) AS chargeback_rev_rete_ica,
      SUM(cl.chargeback_rev_igv) AS chargeback_rev_igv,
      SUM(cl.chargeback_rev_itbms) AS chargeback_rev_itbms,
      SUM(cl.chargeback_reversal) AS reversal,
      SUM(cl.chargeback_reversal_fee) AS reversal_fee,
      SUM(cl.chargeback_reversal_iva) AS reversal_iva,
      SUM(cl.chargeback_reversal_ret_iva) AS reversal_ret_iva,
      SUM(cl.chargeback_reversal_perc_iva) AS reversal_perc_iva,
      SUM(cl.chargeback_reversal_ret_ganancia) AS reversal_ret_ganancia,
      SUM(cl.chargeback_reversal_ret_iibb) AS reversal_ret_iibb,
      SUM(cl.chargeback_reversal_sirtac) AS reversal_sirtac,
      SUM(cl.chargeback_reversal_impuesto_creditos_y_debitos) AS reversal_impuesto_creditos_y_debitos,
      SUM(cl.chargeback_reversal_rete_fuente) AS reversal_rete_fuente,
      SUM(cl.chargeback_reversal_rete_ica) AS reversal_rete_ica,
      SUM(cl.chargeback_reversal_igv) AS reversal_reversal_igv,
      SUM(cl.outros_ajustes) AS outros_ajustes
    FROM
      `ebanx-data-finance-prd`.finance_reconciliation.simetrik_consolidated_grouped AS cl
    LEFT JOIN (
      SELECT
        country, operacao, provider, e_liq_date,
        MAX(file_date) AS latest_file_date
      FROM
       `ebanx-data-finance-prd`.finance_reconciliation.simetrik_consolidated_grouped
      WHERE
        file_date = (SELECT MAX(file_date) FROM `ebanx-data-finance-prd`.finance_reconciliation.simetrik_consolidated_grouped)
      GROUP BY 1,2,3,4
    ) AS lf ON cl.country = lf.country AND cl.operacao = lf.operacao AND cl.provider = lf.provider AND cl.e_liq_date = lf.e_liq_date
    WHERE
      (lf.latest_file_date = cl.file_date OR cl.file_date IS NULL)
      AND (cl.e_liq_date >= '2025-01-01')
    GROUP BY 1,2,3,4,5,6
  ),

  final_data AS (
    SELECT
      cl.file_date,
      INITCAP(COALESCE(cl.country, bd.country)) AS country,
      LOWER(
        CASE
          WHEN (cl.operacao IS NULL OR TRIM(cl.operacao) = '') AND LOWER(bd.recon_class) LIKE '%zilver%' THEN 'zilver'
          WHEN (cl.operacao IS NULL OR TRIM(cl.operacao) = '') AND LOWER(bd.recon_class) LIKE '%local%' THEN 'local'
          WHEN (cl.operacao IS NULL OR TRIM(cl.operacao) = '') AND LOWER(bd.recon_class) LIKE '%xb%' THEN 'xb'
          WHEN (cl.operacao IS NULL OR TRIM(cl.operacao) = '') AND LOWER(bd.recon_class) LIKE '%frontier%' THEN 'frontier'
          ELSE COALESCE(bd.operacao, cl.operacao)
        END
      ) AS operacao,
      COALESCE(cl.provider, bd.recon_class) AS provider_class_recon,
      
      -- REGRA DE FATURA
      CASE 
        WHEN LOWER(COALESCE(cl.country, bd.country)) = 'bolivia' AND LOWER(COALESCE(bd.operacao, cl.operacao)) = 'xb' AND COALESCE(cl.provider, bd.recon_class) = 'pagosnet_xb' THEN 'true'
        WHEN LOWER(COALESCE(cl.country, bd.country)) = 'chile' AND LOWER(COALESCE(bd.operacao, cl.operacao)) = 'xb' AND COALESCE(cl.provider, bd.recon_class) IN ('infinia_xb', 'sencillito_xb', 'servipag_xb') THEN 'true'
        WHEN LOWER(COALESCE(cl.country, bd.country)) = 'chile' AND LOWER(COALESCE(bd.operacao, cl.operacao)) = 'local' AND COALESCE(cl.provider, bd.recon_class) = 'servipag_local' THEN 'true'
        WHEN LOWER(COALESCE(cl.country, bd.country)) = 'colombia' AND LOWER(COALESCE(bd.operacao, cl.operacao)) = 'xb' AND COALESCE(cl.provider, bd.recon_class) = 'nequi_xb' THEN 'true'
        WHEN LOWER(COALESCE(cl.country, bd.country)) = 'mexico' AND LOWER(COALESCE(bd.operacao, cl.operacao)) = 'local' AND COALESCE(cl.provider, bd.recon_class) IN ('stp_local', 'oxxo_local') THEN 'true'
        WHEN LOWER(COALESCE(cl.country, bd.country)) = 'mexico' AND LOWER(COALESCE(bd.operacao, cl.operacao)) = 'xb' AND COALESCE(cl.provider, bd.recon_class) IN ('stp_xb', 'oxxo_xb') THEN 'true'
        WHEN LOWER(COALESCE(cl.country, bd.country)) = 'peru' AND LOWER(COALESCE(bd.operacao, cl.operacao)) = 'xb' AND COALESCE(cl.provider, bd.recon_class) = 'pagosnet_xb' THEN 'true'
        ELSE 'false'
      END AS indicador_fatura,

      cl.acquirer_name,
      -- Valdinei: moeda local e taxa de câmbio  
      fx.to_currency AS currency,  
      CASE   
        WHEN DATE_TRUNC(COALESCE(cl.e_liq_date, bd.reference_date), MONTH) < DATE_TRUNC(CURRENT_DATE(), MONTH)  
          THEN fx.fx_avg_month  
        ELSE fx.fx_avg_last_month  
      END AS fx_rate,
      COALESCE(cl.e_liq_date, bd.reference_date) AS reference_date,
      cl.tpv_gross, cl.payment_ca, cl.payment_fee, cl.payment_antecipation_fee, cl.payment_ca_fee, cl.payment_iva, cl.payment_antecipation_iva,
      cl.payment_ret_iva, cl.payment_perc_iva, cl.payment_ret_ganancia, cl.payment_ret_iibb, cl.payment_sirtac, cl.payment_impuesto_sobre_creditos_y_debitos,
      cl.payment_rete_fuente, cl.payment_rete_ica, cl.payment_igv, cl.payment_itbms, cl.payment_transfer_fee, cl.installment_bbva, cl.installment_citibanamex,
      cl.installment_nubank, cl.installment_mi_stori, cl.refund_gross, cl.refund_rev_fee, cl.refund_rev_antecipation_fee, cl.refund_rev_fee_fixo,
      cl.refund_rev_iva, cl.refund_rev_antecipation_iva, cl.refund_rev_iva_fixo, cl.refund_rev_ret_iva, cl.refund_rev_perc_iva, cl.refund_rev_ret_ganancia,
      cl.refund_rev_ret_iibb, cl.refund_rev_sirtac, cl.refund_rev_impuesto_sobre_creditos_y_debitos, cl.refund_rev_rete_fuente, cl.refund_rev_rete_ica,
      cl.refund_rev_igv, cl.refund_rev_itbms, cl.chargeback_gross, cl.chargeback_rev_fee, cl.chargeback_rev_iva, cl.chargeback_rev_ret_iva,
      cl.chargeback_rev_perc_iva, cl.chargeback_rev_ret_ganancia, cl.chargeback_rev_ret_iibb, cl.chargeback_rev_sirtac, 
      cl.chargeback_rev_impuesto_sobre_creditos_y_debitos, cl.chargeback_rev_rete_fuente, cl.chargeback_rev_rete_ica, cl.chargeback_rev_igv,
      cl.chargeback_rev_itbms, cl.reversal, cl.reversal_fee, cl.reversal_iva, cl.reversal_ret_iva, cl.reversal_perc_iva, cl.reversal_ret_ganancia,
      cl.reversal_ret_iibb, cl.reversal_sirtac, cl.reversal_impuesto_creditos_y_debitos, cl.reversal_rete_fuente, cl.reversal_rete_ica,
      cl.reversal_reversal_igv, cl.outros_ajustes, bd.amount AS cashflow, bd.country AS bank_data_country, bd.chargeback AS bank_data_chargeback
    FROM
      consolidated_data AS cl
    FULL OUTER JOIN
      bank_data AS bd
    ON
      cl.e_liq_date = bd.reference_date AND cl.provider = bd.recon_class AND cl.operacao = bd.operacao
-- Valdinei: JOIN com taxa de câmbio USD (padrão EBANX)
LEFT JOIN fx_rates fx  
      ON fx.from_country = INITCAP(COALESCE(cl.country, bd.country))  
      AND fx.start_date = DATE_TRUNC(COALESCE(cl.e_liq_date, bd.reference_date), MONTH)  
      AND fx.end_date = (  
        CASE   
          WHEN DATE_TRUNC(COALESCE(cl.e_liq_date, bd.reference_date), MONTH) < DATE_TRUNC(CURRENT_DATE(), MONTH)  
            THEN LAST_DAY(COALESCE(cl.e_liq_date, bd.reference_date), MONTH)  
          ELSE CAST(COALESCE(cl.e_liq_date, bd.reference_date) AS DATE)  
        END  
      )  
      AND fx.is_ccl = (  
        CASE   
          WHEN LOWER(COALESCE(cl.country, bd.country)) = 'argentina'   
               AND LOWER(COALESCE(bd.operacao, cl.operacao)) = 'zilver'   
          THEN TRUE   
          ELSE FALSE   
        END  
      )

    WHERE
      COALESCE(cl.e_liq_date, bd.reference_date) >= '2025-01-01'
  )
-- Valdinei: moeda local e taxa de câmbio
SELECT
  file_date,
  country,
  currency,  -- moeda local (BRL, MXN, ARS, etc)
  operacao,
  provider_class_recon,
  indicador_fatura,
  acquirer_name,
  reference_date,
  SUM (IFNULL(tpv_gross,0)) AS tpv_gross,
  SUM (IFNULL(payment_ca,0)) AS payment_ca,
  SUM (IFNULL(payment_fee,0)) AS payment_fee,
  SUM (IFNULL(payment_antecipation_fee,0)) AS payment_antecipation_fee,
  SUM (IFNULL(payment_ca_fee,0)) AS payment_ca_fee,
  SUM (IFNULL(payment_iva,0)) AS payment_iva,
  SUM (IFNULL(payment_antecipation_iva,0)) AS payment_antecipation_iva,
  SUM (IFNULL(payment_ret_iva,0)) AS payment_ret_iva,
  SUM (IFNULL(payment_perc_iva,0)) AS payment_perc_iva,
  SUM (IFNULL(payment_ret_ganancia,0)) AS payment_ret_ganancia,
  SUM (IFNULL(payment_ret_iibb,0)) AS payment_ret_iibb,
  SUM (IFNULL(payment_sirtac,0)) AS payment_sirtac,
  SUM (IFNULL(payment_impuesto_sobre_creditos_y_debitos,0)) AS payment_impuesto_sobre_creditos_y_debitos,
  SUM (IFNULL(payment_rete_fuente,0)) AS payment_rete_fuente,
  SUM (IFNULL(payment_rete_ica,0)) AS payment_rete_ica,
  SUM (IFNULL(payment_igv,0)) AS payment_igv,
  SUM (IFNULL(payment_itbms,0)) AS payment_itbms,
  SUM (IFNULL(payment_transfer_fee,0)) AS payment_transfer_fee,
  SUM (IFNULL(installment_bbva,0)) AS installment_bbva,
  SUM (IFNULL(installment_citibanamex,0)) AS installment_citibanamex,
  SUM (IFNULL(installment_nubank,0)) AS installment_nubank,
  SUM (IFNULL(installment_mi_stori,0)) AS installment_mi_stori,
  
  -- Somas Complexas Originais
  SUM(IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0) - IFNULL(payment_fee, 0) - IFNULL(payment_antecipation_fee, 0) - IFNULL(payment_ca_fee, 0) - IFNULL(payment_iva, 0) - IFNULL(payment_antecipation_iva, 0) - IFNULL(payment_ret_iva, 0) - IFNULL(payment_perc_iva, 0) - IFNULL(payment_ret_ganancia, 0) - IFNULL(payment_ret_iibb, 0) - IFNULL(payment_sirtac, 0) - IFNULL(payment_impuesto_sobre_creditos_y_debitos, 0) - (CASE WHEN provider_class_recon = 'placetopay_xb' THEN 0 ELSE IFNULL(payment_rete_fuente, 0) END) - IFNULL(payment_rete_ica, 0) - IFNULL(payment_igv, 0) - IFNULL(payment_itbms, 0) - IFNULL(payment_transfer_fee, 0)) AS payment_net,

  SUM (IFNULL(refund_gross,0)) AS refund_gross,
  SUM (IFNULL(refund_rev_fee,0)) AS refund_rev_fee,
  SUM (IFNULL(refund_rev_antecipation_fee,0)) AS refund_rev_antecipation_fee,
  SUM (IFNULL(refund_rev_fee_fixo,0)) AS refund_rev_fee_fixo,
  SUM (IFNULL(refund_rev_iva,0)) AS refund_rev_iva,
  SUM (IFNULL(refund_rev_antecipation_iva,0)) AS refund_rev_antecipation_iva,
  SUM (IFNULL(refund_rev_iva_fixo,0)) AS refund_rev_iva_fixo,
  SUM (IFNULL(refund_rev_ret_iva,0)) AS refund_rev_ret_iva,
  SUM (IFNULL(refund_rev_perc_iva,0)) AS refund_rev_perc_iva,
  SUM (IFNULL(refund_rev_ret_ganancia,0)) AS refund_rev_ret_ganancia,
  SUM (IFNULL(refund_rev_ret_iibb,0)) AS refund_rev_ret_iibb,
  SUM (IFNULL(refund_rev_sirtac,0)) AS refund_rev_sirtac,
  SUM (IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos,0)) AS refund_rev_impuesto_sobre_creditos_y_debitos,
  SUM (IFNULL(refund_rev_rete_fuente,0)) AS refund_rev_rete_fuente,
  SUM (IFNULL(refund_rev_rete_ica,0)) AS refund_rev_rete_ica,
  SUM (IFNULL(refund_rev_igv,0)) AS refund_rev_igv,
  SUM (IFNULL(refund_rev_itbms,0)) AS refund_rev_itbms,
  SUM(IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee, 0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0) - IFNULL(refund_rev_itbms, 0)) AS refund_net,
  
  SUM(ABS(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END)) AS chargeback_gross,
  SUM(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END) AS chargeback_rev_fee,
  SUM (IFNULL(chargeback_rev_iva,0)) AS chargeback_rev_iva,
  SUM (IFNULL(chargeback_rev_ret_iva,0)) AS chargeback_rev_ret_iva,
  SUM (IFNULL(chargeback_rev_perc_iva,0)) AS chargeback_rev_perc_iva,
  SUM (IFNULL(chargeback_rev_ret_ganancia,0)) AS chargeback_rev_ret_ganancia,
  SUM (IFNULL(chargeback_rev_ret_iibb,0)) AS chargeback_rev_ret_iibb,
  SUM (IFNULL(chargeback_rev_sirtac,0)) AS chargeback_rev_sirtac,
  SUM (IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos,0)) AS chargeback_rev_impuesto_sobre_creditos_y_debitos,
  SUM (IFNULL(chargeback_rev_rete_fuente,0)) AS chargeback_rev_rete_fuente,
  SUM (IFNULL(chargeback_rev_rete_ica,0)) AS chargeback_rev_rete_ica,
  SUM (IFNULL(chargeback_rev_igv,0)) AS chargeback_rev_igv,
  SUM (IFNULL(chargeback_rev_itbms,0)) AS chargeback_rev_itbms,
  SUM(ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL (chargeback_rev_rete_ica, 0) - IFNULL(chargeback_rev_igv, 0) - IFNULL(chargeback_rev_itbms, 0))) AS chargeback_net,

  SUM (IFNULL(reversal,0)) AS reversal,
  SUM (IFNULL(reversal_fee,0)) AS reversal_fee,
  SUM (IFNULL(reversal_iva,0)) AS reversal_iva,
  SUM (IFNULL(reversal_ret_iva,0)) AS reversal_ret_iva,
  SUM (IFNULL(reversal_perc_iva,0)) AS reversal_perc_iva,
  SUM (IFNULL(reversal_ret_ganancia,0)) AS reversal_ret_ganancia,
  SUM (IFNULL(reversal_ret_iibb,0)) AS reversal_ret_iibb,
  SUM (IFNULL(reversal_sirtac,0)) AS reversal_sirtac,
  SUM (IFNULL(reversal_impuesto_creditos_y_debitos,0)) AS reversal_impuesto_creditos_y_debitos,
  SUM (IFNULL(reversal_rete_fuente,0)) AS reversal_rete_fuente,
  SUM (IFNULL(reversal_rete_ica,0)) AS reversal_rete_ica,
  SUM (IFNULL(reversal_reversal_igv,0)) AS reversal_reversal_igv,
  SUM(IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0)) AS reversal_net,
  
  SUM (IFNULL(outros_ajustes,0)) AS outros_ajustes,
  
  -- Campos originais de Saldo Com e Sem Fatura
  SUM( (IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0) - IFNULL(refund_rev_itbms, 0)) -IFNULL(refund_rev_fee_fixo,0)-IFNULL(refund_rev_iva_fixo,0) - ((ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0) - IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) -IFNULL(outros_ajustes,0) ) AS a_receber_com_fatura,

  SUM( (IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0) - IFNULL(payment_fee, 0) - IFNULL(payment_antecipation_fee, 0) - IFNULL(payment_ca_fee, 0) - IFNULL(payment_iva, 0) - IFNULL(payment_antecipation_iva, 0) - IFNULL(payment_ret_iva, 0) - IFNULL(payment_perc_iva, 0) - IFNULL(payment_ret_ganancia, 0) - IFNULL(payment_ret_iibb, 0) - IFNULL(payment_sirtac, 0) - IFNULL(payment_impuesto_sobre_creditos_y_debitos, 0) - (CASE WHEN provider_class_recon = 'placetopay_xb' THEN 0 ELSE IFNULL(payment_rete_fuente, 0) END) - IFNULL(payment_rete_ica, 0) - IFNULL(payment_igv, 0) - IFNULL(payment_itbms, 0) - IFNULL(payment_transfer_fee, 0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0)- IFNULL(refund_rev_itbms, 0))- IFNULL(refund_rev_fee_fixo, 0)- IFNULL(refund_rev_iva_fixo, 0) - ((ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0)- IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) -IFNULL(outros_ajustes,0) ) AS a_receber_sem_fatura,
  
  SUM (IFNULL(cashflow,0)) AS cashflow,
  
  -- >>>>> NOVO CAMPO: A RECEBER (DINÂMICO) <<<<<
  SUM(
    CASE 
      WHEN indicador_fatura = 'true' THEN
        -- Fórmula do A Receber Com Fatura (Bruto)
        ((IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0)- IFNULL(refund_rev_itbms, 0))- IFNULL(refund_rev_fee_fixo, 0) - IFNULL(refund_rev_iva_fixo, 0) - ((ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0) - IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) -IFNULL(outros_ajustes,0) )
      ELSE 
        -- Fórmula do A Receber Sem Fatura (Líquido)
        ((IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0) - IFNULL(payment_fee, 0) - IFNULL(payment_antecipation_fee, 0) - IFNULL(payment_ca_fee, 0) - IFNULL(payment_iva, 0) - IFNULL(payment_antecipation_iva, 0) - IFNULL(payment_ret_iva, 0) - IFNULL(payment_perc_iva, 0) - IFNULL(payment_ret_ganancia, 0) - IFNULL(payment_ret_iibb, 0) - IFNULL(payment_sirtac, 0) - IFNULL(payment_impuesto_sobre_creditos_y_debitos, 0) - (CASE WHEN provider_class_recon = 'placetopay_xb' THEN 0 ELSE IFNULL(payment_rete_fuente, 0) END) - IFNULL(payment_rete_ica, 0) - IFNULL(payment_igv, 0) - IFNULL(payment_itbms, 0) - IFNULL(payment_transfer_fee, 0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0)- IFNULL(refund_rev_itbms, 0)) - IFNULL(refund_rev_fee_fixo, 0)- IFNULL(refund_rev_iva_fixo, 0) - ((ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0)- IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) -IFNULL(outros_ajustes,0) )
    END
  ) AS a_receber,

  SUM( (IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0)- IFNULL(refund_rev_itbms, 0))- IFNULL(refund_rev_fee_fixo, 0) - IFNULL(refund_rev_iva_fixo, 0) - ((ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0) - IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) -IFNULL(outros_ajustes,0) - IFNULL(cashflow, 0) ) AS saldo_diario_com_fatura,
  
  SUM( (IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0) - IFNULL(payment_fee, 0) - IFNULL(payment_antecipation_fee, 0) - IFNULL(payment_ca_fee, 0) - IFNULL(payment_iva, 0) - IFNULL(payment_antecipation_iva, 0) - IFNULL(payment_ret_iva, 0) - IFNULL(payment_perc_iva, 0) - IFNULL(payment_ret_ganancia, 0) - IFNULL(payment_ret_iibb, 0) - IFNULL(payment_sirtac, 0) - IFNULL(payment_impuesto_sobre_creditos_y_debitos, 0) - (CASE WHEN provider_class_recon = 'placetopay_xb' THEN 0 ELSE IFNULL(payment_rete_fuente, 0) END) - IFNULL(payment_rete_ica, 0) - IFNULL(payment_igv, 0) - IFNULL(payment_itbms, 0) - IFNULL(payment_transfer_fee, 0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0)- IFNULL(refund_rev_itbms, 0)) - IFNULL(refund_rev_fee_fixo, 0)- IFNULL(refund_rev_iva_fixo, 0) - ((ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0)- IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) -IFNULL(outros_ajustes,0) - IFNULL(cashflow, 0) ) AS saldo_diario_sem_fatura,

  -- SALDO DIÁRIO (CALCULADO AUTOMATICAMENTE - JÁ EXISTENTE)
  SUM(
    CASE 
      WHEN indicador_fatura = 'true' THEN 
        ((IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0)- IFNULL(refund_rev_itbms, 0))- IFNULL(refund_rev_fee_fixo, 0) - IFNULL(refund_rev_iva_fixo, 0) - ((ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0) - IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) -IFNULL(outros_ajustes,0) - IFNULL(cashflow, 0) )
      ELSE 
        ((IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0) - IFNULL(payment_fee, 0) - IFNULL(payment_antecipation_fee, 0) - IFNULL(payment_ca_fee, 0) - IFNULL(payment_iva, 0) - IFNULL(payment_antecipation_iva, 0) - IFNULL(payment_ret_iva, 0) - IFNULL(payment_perc_iva, 0) - IFNULL(payment_ret_ganancia, 0) - IFNULL(payment_ret_iibb, 0) - IFNULL(payment_sirtac, 0) - IFNULL(payment_impuesto_sobre_creditos_y_debitos, 0) - (CASE WHEN provider_class_recon = 'placetopay_xb' THEN 0 ELSE IFNULL(payment_rete_fuente, 0) END) - IFNULL(payment_rete_ica, 0) - IFNULL(payment_igv, 0) - IFNULL(payment_itbms, 0) - IFNULL(payment_transfer_fee, 0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0)- IFNULL(refund_rev_itbms, 0)) - IFNULL(refund_rev_fee_fixo, 0)- IFNULL(refund_rev_iva_fixo, 0) - ((ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0)- IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) -IFNULL(outros_ajustes,0) - IFNULL(cashflow, 0) )
    END
  ) AS saldo_diario,
-- =========================================================================  
  -- Valdinei: Conversões para USD (padrão EBANX - fx_avg_month / fx_avg_last_month)  
  -- =========================================================================  
  
  -- Valdinei: Payments USD  
  SUM(SAFE_DIVIDE(IFNULL(tpv_gross, 0), fx_rate)) AS tpv_gross_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_ca, 0), fx_rate)) AS payment_ca_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_fee, 0), fx_rate)) AS payment_fee_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_antecipation_fee, 0), fx_rate)) AS payment_antecipation_fee_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_ca_fee, 0), fx_rate)) AS payment_ca_fee_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_iva, 0), fx_rate)) AS payment_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_antecipation_iva, 0), fx_rate)) AS payment_antecipation_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_ret_iva, 0), fx_rate)) AS payment_ret_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_perc_iva, 0), fx_rate)) AS payment_perc_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_ret_ganancia, 0), fx_rate)) AS payment_ret_ganancia_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_ret_iibb, 0), fx_rate)) AS payment_ret_iibb_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_sirtac, 0), fx_rate)) AS payment_sirtac_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_impuesto_sobre_creditos_y_debitos, 0), fx_rate)) AS payment_impuesto_sobre_creditos_y_debitos_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_rete_fuente, 0), fx_rate)) AS payment_rete_fuente_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_rete_ica, 0), fx_rate)) AS payment_rete_ica_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_igv, 0), fx_rate)) AS payment_igv_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_itbms, 0), fx_rate)) AS payment_itbms_usd,  
  SUM(SAFE_DIVIDE(IFNULL(payment_transfer_fee, 0), fx_rate)) AS payment_transfer_fee_usd,  
  SUM(SAFE_DIVIDE(IFNULL(installment_bbva, 0), fx_rate)) AS installment_bbva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(installment_citibanamex, 0), fx_rate)) AS installment_citibanamex_usd,  
  SUM(SAFE_DIVIDE(IFNULL(installment_nubank, 0), fx_rate)) AS installment_nubank_usd,  
  SUM(SAFE_DIVIDE(IFNULL(installment_mi_stori, 0), fx_rate)) AS installment_mi_stori_usd,  
  
  -- Valdinei: Refunds USD  
  SUM(SAFE_DIVIDE(IFNULL(refund_gross, 0), fx_rate)) AS refund_gross_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_fee, 0), fx_rate)) AS refund_rev_fee_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_antecipation_fee, 0), fx_rate)) AS refund_rev_antecipation_fee_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_fee_fixo, 0), fx_rate)) AS refund_rev_fee_fixo_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_iva, 0), fx_rate)) AS refund_rev_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_antecipation_iva, 0), fx_rate)) AS refund_rev_antecipation_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_iva_fixo, 0), fx_rate)) AS refund_rev_iva_fixo_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_ret_iva, 0), fx_rate)) AS refund_rev_ret_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_perc_iva, 0), fx_rate)) AS refund_rev_perc_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_ret_ganancia, 0), fx_rate)) AS refund_rev_ret_ganancia_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_ret_iibb, 0), fx_rate)) AS refund_rev_ret_iibb_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_sirtac, 0), fx_rate)) AS refund_rev_sirtac_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0), fx_rate)) AS refund_rev_impuesto_sobre_creditos_y_debitos_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_rete_fuente, 0), fx_rate)) AS refund_rev_rete_fuente_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_rete_ica, 0), fx_rate)) AS refund_rev_rete_ica_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_igv, 0), fx_rate)) AS refund_rev_igv_usd,  
  SUM(SAFE_DIVIDE(IFNULL(refund_rev_itbms, 0), fx_rate)) AS refund_rev_itbms_usd,  
  
  -- Valdinei: Chargebacks USD  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_gross, 0), fx_rate)) AS chargeback_gross_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_fee, 0), fx_rate)) AS chargeback_rev_fee_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_iva, 0), fx_rate)) AS chargeback_rev_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_ret_iva, 0), fx_rate)) AS chargeback_rev_ret_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_perc_iva, 0), fx_rate)) AS chargeback_rev_perc_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_ret_ganancia, 0), fx_rate)) AS chargeback_rev_ret_ganancia_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_ret_iibb, 0), fx_rate)) AS chargeback_rev_ret_iibb_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_sirtac, 0), fx_rate)) AS chargeback_rev_sirtac_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0), fx_rate)) AS chargeback_rev_impuesto_sobre_creditos_y_debitos_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_rete_fuente, 0), fx_rate)) AS chargeback_rev_rete_fuente_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_rete_ica, 0), fx_rate)) AS chargeback_rev_rete_ica_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_igv, 0), fx_rate)) AS chargeback_rev_igv_usd,  
  SUM(SAFE_DIVIDE(IFNULL(chargeback_rev_itbms, 0), fx_rate)) AS chargeback_rev_itbms_usd,  
  
  -- Valdinei: Reversals USD  
  SUM(SAFE_DIVIDE(IFNULL(reversal, 0), fx_rate)) AS reversal_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_fee, 0), fx_rate)) AS reversal_fee_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_iva, 0), fx_rate)) AS reversal_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_ret_iva, 0), fx_rate)) AS reversal_ret_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_perc_iva, 0), fx_rate)) AS reversal_perc_iva_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_ret_ganancia, 0), fx_rate)) AS reversal_ret_ganancia_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_ret_iibb, 0), fx_rate)) AS reversal_ret_iibb_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_sirtac, 0), fx_rate)) AS reversal_sirtac_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_impuesto_creditos_y_debitos, 0), fx_rate)) AS reversal_impuesto_creditos_y_debitos_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_rete_fuente, 0), fx_rate)) AS reversal_rete_fuente_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_rete_ica, 0), fx_rate)) AS reversal_rete_ica_usd,  
  SUM(SAFE_DIVIDE(IFNULL(reversal_reversal_igv, 0), fx_rate)) AS reversal_reversal_igv_usd,  
  
  -- Valdinei: Outros USD  
  SUM(SAFE_DIVIDE(IFNULL(outros_ajustes, 0), fx_rate)) AS outros_ajustes_usd,  
  SUM(SAFE_DIVIDE(IFNULL(cashflow, 0), fx_rate)) AS cashflow_usd,  
  
  -- Valdinei: Payment Net USD  
  SUM(SAFE_DIVIDE(  
    IFNULL(tpv_gross, 0) + IFNULL(payment_ca, 0) - IFNULL(payment_fee, 0) - IFNULL(payment_antecipation_fee, 0) - IFNULL(payment_ca_fee, 0) - IFNULL(payment_iva, 0) - IFNULL(payment_antecipation_iva, 0) - IFNULL(payment_ret_iva, 0) - IFNULL(payment_perc_iva, 0) - IFNULL(payment_ret_ganancia, 0) - IFNULL(payment_ret_iibb, 0) - IFNULL(payment_sirtac, 0) - IFNULL(payment_impuesto_sobre_creditos_y_debitos, 0) - (CASE WHEN provider_class_recon = 'placetopay_xb' THEN 0 ELSE IFNULL(payment_rete_fuente, 0) END) - IFNULL(payment_rete_ica, 0) - IFNULL(payment_igv, 0) - IFNULL(payment_itbms, 0) - IFNULL(payment_transfer_fee, 0),  
    fx_rate  
  )) AS payment_net_usd,  
  
  -- Valdinei: A Receber USD (usa mesma lógica indicador_fatura)  
  SUM(SAFE_DIVIDE(  
    CASE   
      WHEN indicador_fatura = 'true' THEN   
        (IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0) - IFNULL(refund_rev_itbms, 0)) - IFNULL(refund_rev_fee_fixo,0) - IFNULL(refund_rev_iva_fixo,0) - (ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0) - IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0)) - IFNULL(outros_ajustes,0)  
      ELSE   
        (IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0) - IFNULL(payment_fee, 0) - IFNULL(payment_antecipation_fee, 0) - IFNULL(payment_ca_fee, 0) - IFNULL(payment_iva, 0) - IFNULL(payment_antecipation_iva, 0) - IFNULL(payment_ret_iva, 0) - IFNULL(payment_perc_iva, 0) - IFNULL(payment_ret_ganancia, 0) - IFNULL(payment_ret_iibb, 0) - IFNULL(payment_sirtac, 0) - IFNULL(payment_impuesto_sobre_creditos_y_debitos, 0) - (CASE WHEN provider_class_recon = 'placetopay_xb' THEN 0 ELSE IFNULL(payment_rete_fuente, 0) END) - IFNULL(payment_rete_ica, 0) - IFNULL(payment_igv, 0) - IFNULL(payment_itbms, 0) - IFNULL(payment_transfer_fee, 0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0) - IFNULL(refund_rev_itbms, 0)) - IFNULL(refund_rev_fee_fixo, 0) - IFNULL(refund_rev_iva_fixo, 0) - (ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0) - IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0)) - IFNULL(outros_ajustes,0)  
    END,  
    fx_rate  
  )) AS a_receber_usd,  
  
  -- Valdinei: Saldo Diário USD  
  SUM(SAFE_DIVIDE(  
    CASE   
      WHEN indicador_fatura = 'true' THEN   
        ((IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0) - IFNULL(refund_rev_itbms, 0)) - IFNULL(refund_rev_fee_fixo, 0) - IFNULL(refund_rev_iva_fixo, 0) - (ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0) - IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) - IFNULL(outros_ajustes,0) - IFNULL(cashflow, 0)  
      ELSE   
        ((IFNULL(tpv_gross, 0) + IFNULL(payment_ca,0) - IFNULL(payment_fee, 0) - IFNULL(payment_antecipation_fee, 0) - IFNULL(payment_ca_fee, 0) - IFNULL(payment_iva, 0) - IFNULL(payment_antecipation_iva, 0) - IFNULL(payment_ret_iva, 0) - IFNULL(payment_perc_iva, 0) - IFNULL(payment_ret_ganancia, 0) - IFNULL(payment_ret_iibb, 0) - IFNULL(payment_sirtac, 0) - IFNULL(payment_impuesto_sobre_creditos_y_debitos, 0) - (CASE WHEN provider_class_recon = 'placetopay_xb' THEN 0 ELSE IFNULL(payment_rete_fuente, 0) END) - IFNULL(payment_rete_ica, 0) - IFNULL(payment_igv, 0) - IFNULL(payment_itbms, 0) - IFNULL(payment_transfer_fee, 0)) - (IFNULL(refund_gross, 0) - IFNULL(refund_rev_fee, 0) - IFNULL(refund_rev_antecipation_fee,0) - IFNULL(refund_rev_iva, 0) - IFNULL(refund_rev_antecipation_iva, 0) - IFNULL(refund_rev_ret_iva, 0) - IFNULL(refund_rev_perc_iva, 0) - IFNULL(refund_rev_ret_ganancia, 0) - IFNULL(refund_rev_ret_iibb, 0) - IFNULL(refund_rev_sirtac, 0) - IFNULL(refund_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(refund_rev_rete_fuente, 0) - IFNULL(refund_rev_rete_ica, 0) - IFNULL(refund_rev_igv, 0) - IFNULL(refund_rev_itbms, 0)) - IFNULL(refund_rev_fee_fixo, 0) - IFNULL(refund_rev_iva_fixo, 0) - (ABS(IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN cashflow ELSE chargeback_gross END, 0) - IFNULL(CASE WHEN bank_data_country = 'mexico' AND bank_data_chargeback != 'others' THEN 0 ELSE chargeback_rev_fee END, 0) - IFNULL(chargeback_rev_iva, 0) - IFNULL(chargeback_rev_ret_iva, 0) - IFNULL(chargeback_rev_perc_iva, 0) - IFNULL(chargeback_rev_ret_ganancia, 0) - IFNULL(chargeback_rev_ret_iibb, 0) - IFNULL(chargeback_rev_sirtac, 0) - IFNULL(chargeback_rev_impuesto_sobre_creditos_y_debitos, 0) - IFNULL(chargeback_rev_rete_fuente, 0) - IFNULL(chargeback_rev_rete_ica,0) - IFNULL(chargeback_rev_igv, 0) - IFNULL(chargeback_rev_itbms, 0))) - (IFNULL(reversal, 0) - IFNULL(reversal_fee, 0) - IFNULL(reversal_iva, 0) - IFNULL(reversal_ret_iva, 0) - IFNULL(reversal_perc_iva, 0) - IFNULL(reversal_ret_ganancia, 0) - IFNULL(reversal_ret_iibb, 0) - IFNULL(reversal_sirtac, 0) - IFNULL(reversal_impuesto_creditos_y_debitos, 0) - IFNULL(reversal_rete_fuente, 0) - IFNULL(reversal_rete_ica, 0) - IFNULL(reversal_reversal_igv, 0))) - IFNULL(outros_ajustes,0) - IFNULL(cashflow, 0)  
    END,  
    fx_rate  
  )) AS saldo_diario_usd
FROM
  final_data
GROUP BY
  file_date,
  country,
  currency,
  operacao,
  provider_class_recon,
  indicador_fatura,
  acquirer_name,
  reference_date
ORDER BY
  file_date,
  country,
  reference_date,
  operacao,
  provider_class_recon,
  acquirer_name;