-- Количество клиентов и доля дефолтов
SELECT
    COUNT(id) AS number_of_clients,
    ROUND(SUM(dpnm)::NUMERIC / COUNT(id), 4) AS percentage_of_defaults
FROM credit_default;

-- Средний и медианный LIMIT_BAL по группам dpnm
SELECT
    dpnm,
    ROUND(AVG(limit_bal), 2) AS avg_limit_bal,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY limit_bal) AS median_limit_bal
FROM credit_default
GROUP BY dpnm;

-- Среднее количество месяцев с просрочкой > 0 для дефолтных и недефолтных клиентов
SELECT
    dpnm,
    ROUND(AVG(
        (pay_1 > 0)::INT +
        (pay_2 > 0)::INT +
        (pay_3 > 0)::INT +
        (pay_4 > 0)::INT +
        (pay_5 > 0)::INT +
        (pay_6 > 0)::INT
    ), 1) AS avg_months_overdue
FROM credit_default
GROUP BY dpnm;

-- Топ-3 возрастные группы с наибольшей долей дефолтов
WITH part_default AS (
    SELECT
        age,
        ROUND(SUM(dpnm)::NUMERIC / COUNT(age), 4) AS part_of_default
    FROM credit_default
    GROUP BY age
),
ranked AS (
    SELECT
        age,
        part_of_default,
        DENSE_RANK() OVER (ORDER BY part_of_default DESC) AS rn
    FROM part_default
)
SELECT
    age,
    part_of_default
FROM ranked
WHERE rn <= 3
ORDER BY part_of_default DESC;

-- Создать признак total_delay_months — количество месяцев с просрочкой > 0.
ALTER TABLE credit_default ADD COLUMN total_delay_months INTEGER;

UPDATE credit_default
SET total_delay_months =
    (CASE WHEN PAY_1 > 0 THEN 1 ELSE 0 END +
     CASE WHEN PAY_2 > 0 THEN 1 ELSE 0 END +
     CASE WHEN PAY_3 > 0 THEN 1 ELSE 0 END +
     CASE WHEN PAY_4 > 0 THEN 1 ELSE 0 END +
     CASE WHEN PAY_5 > 0 THEN 1 ELSE 0 END +
     CASE WHEN PAY_6 > 0 THEN 1 ELSE 0 END);

-- Разбить клиентов на 3 группы риска
ALTER TABLE credit_default ADD COLUMN risk_group VARCHAR(20);

UPDATE credit_default
SET risk_group = CASE
    WHEN total_delay_months = 0 THEN 'low'
    WHEN total_delay_months IN (1, 2) THEN 'medium'
    WHEN total_delay_months >= 3 THEN 'high'
END;

-- Доля дефолта в каждой группе риска
SELECT
    risk_group,
    ROUND(SUM(dpnm)::NUMERIC / COUNT(risk_group), 4) AS part_of_default
FROM credit_default
GROUP BY risk_group;

-- Анализ EDUCATION и MARRIAGE
SELECT
    education,
    COUNT(*) AS total,
    SUM(dpnm) AS defaults,
    ROUND(100.0 * SUM(dpnm) / COUNT(*), 2) AS default_rate
FROM credit_default
GROUP BY education
ORDER BY education;

SELECT
    marriage,
    COUNT(*) AS total,
    SUM(dpnm) AS defaults,
    ROUND(100.0 * SUM(dpnm) / COUNT(*), 2) AS default_rate
FROM credit_default
GROUP BY marriage
ORDER BY marriage;