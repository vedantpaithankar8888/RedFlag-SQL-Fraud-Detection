-- =====================================================================
-- RedFlag: The Fraud Files — Fraud Detection Engine
-- Student: Vedant Paithankar | Batch: DS
-- =====================================================================

USE redflag;

-- =====================================================================
-- PATTERN 1 · VELOCITY FRAUD
-- Logic: Flagging accounts executing 30 or more transactions on a single day.
-- =====================================================================
SELECT
    user_id,
    DATE(txn_time) AS activity_date,
    COUNT(*) AS txn_count
FROM transactions
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY txn_count DESC, activity_date ASC;


-- =====================================================================
-- PATTERN 2 · ROUND-AMOUNT CLUSTERING
-- Logic: Identifying accounts with 15+ exact round-value transactions.
-- =====================================================================
SELECT
    user_id,
    COUNT(*) AS round_amount_txns
FROM transactions
WHERE amount IN (100.00, 200.00, 500.00, 1000.00, 2000.00, 5000.00, 10000.00)
GROUP BY user_id
HAVING COUNT(*) >= 15
ORDER BY round_amount_txns DESC;


-- =====================================================================
-- PATTERN 3 · CARD TESTING
-- Logic: Detecting accounts running 30+ micro-transactions (< ₹10) in a day.
-- =====================================================================
SELECT
    user_id,
    DATE(txn_time) AS test_date,
    COUNT(*) AS micro_txn_count
FROM transactions
WHERE amount < 10.00
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY micro_txn_count DESC;


-- =====================================================================
-- PATTERN 4 · FAILED-THEN-SUCCEEDED
-- Logic: 20+ pairs of FAILED followed by SUCCESS for the same amount
--        within an exact 120-second (2-minute) window.
-- =====================================================================
SELECT
    t_fail.user_id,
    COUNT(*) AS rapid_retry_pairs
FROM transactions AS t_fail
INNER JOIN transactions AS t_ok
    ON t_fail.user_id = t_ok.user_id
   AND t_fail.amount = t_ok.amount
   AND t_fail.status = 'FAILED'
   AND t_ok.status = 'SUCCESS'
   AND t_ok.txn_time > t_fail.txn_time
   AND TIMESTAMPDIFF(SECOND, t_fail.txn_time, t_ok.txn_time) <= 120
GROUP BY t_fail.user_id
HAVING COUNT(*) >= 20
ORDER BY rapid_retry_pairs DESC;


-- =====================================================================
-- PATTERN 5 · ODD-HOUR CONCENTRATION
-- Logic: Accounts with >= 30 total transactions where at least 80% occur
--        between 02:00 AM and 04:59 AM.
-- =====================================================================
SELECT
    user_id,
    COUNT(*) AS total_txns,
    SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) AS odd_hour_txns,
    ROUND(
        SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS odd_hour_pct
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 30
   AND (SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) / COUNT(*)) >= 0.80
ORDER BY odd_hour_pct DESC, total_txns DESC;


-- =====================================================================
-- PATTERN 6 · MULE ACCOUNTS
-- Logic: 5+ instances where a CREDIT is followed within 30 minutes
--        (1800 seconds) by a DEBIT of at least 70% of the credit amount.
-- =====================================================================
SELECT
    cr.user_id,
    COUNT(*) AS rapid_drain_events
FROM transactions AS cr
INNER JOIN transactions AS db
    ON cr.user_id = db.user_id
   AND cr.txn_type = 'CREDIT'
   AND db.txn_type = 'DEBIT'
   AND db.txn_time > cr.txn_time
   AND TIMESTAMPDIFF(SECOND, cr.txn_time, db.txn_time) <= 1800
   AND db.amount >= (0.70 * cr.amount)
GROUP BY cr.user_id
HAVING COUNT(*) >= 5
ORDER BY rapid_drain_events DESC;


-- =====================================================================
-- PATTERN 7 · REFUND ABUSE
-- Logic: Accounts with >= 20 total transactions and a refund share > 40%.
-- =====================================================================
SELECT
    user_id,
    COUNT(*) AS total_txns,
    SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) AS refund_count,
    ROUND(
        SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS refund_pct
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 20
   AND (SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) / COUNT(*)) > 0.40
ORDER BY refund_pct DESC, total_txns DESC;


-- =====================================================================
-- PATTERN 8 · MERCHANT COLLUSION
-- Logic: Merchants where the top 5 users generate > 60% of total volume.
-- =====================================================================
WITH merchant_user_spend AS (
    SELECT
        merchant_id,
        user_id,
        SUM(amount) AS user_volume
    FROM transactions
    GROUP BY merchant_id, user_id
),
ranked_spenders AS (
    SELECT
        merchant_id,
        user_id,
        user_volume,
        ROW_NUMBER() OVER (PARTITION BY merchant_id ORDER BY user_volume DESC) AS spend_rank
    FROM merchant_user_spend
),
top5_volume AS (
    SELECT
        merchant_id,
        SUM(user_volume) AS top5_spend
    FROM ranked_spenders
    WHERE spend_rank <= 5
    GROUP BY merchant_id
),
merchant_totals AS (
    SELECT
        merchant_id,
        SUM(amount) AS total_spend
    FROM transactions
    GROUP BY merchant_id
)
SELECT
    mt.merchant_id,
    ROUND(tv.top5_spend, 2) AS top5_volume,
    ROUND(mt.total_spend, 2) AS total_volume,
    ROUND((tv.top5_spend * 100.0) / mt.total_spend, 2) AS top5_share_pct
FROM merchant_totals AS mt
INNER JOIN top5_volume AS tv
    ON mt.merchant_id = tv.merchant_id
WHERE (tv.top5_spend / mt.total_spend) > 0.60
ORDER BY top5_share_pct DESC;


-- =====================================================================
-- PATTERN 9 · JUST-UNDER-THRESHOLD (STRUCTURING)
-- Logic: Accounts executing 10+ transactions of exactly ₹9,999.00.
-- =====================================================================
SELECT
    user_id,
    COUNT(*) AS structured_txns
FROM transactions
WHERE amount = 9999.00
GROUP BY user_id
HAVING COUNT(*) >= 10
ORDER BY structured_txns DESC;


-- =====================================================================
-- PATTERN 10 · DORMANT-THEN-ACTIVE (ACCOUNT TAKEOVER)
-- Logic: Accounts inactive for 90+ days followed by a burst of 15+ txns.
-- =====================================================================
WITH user_timeline AS (
    SELECT
        user_id,
        txn_id,
        txn_time,
        LAG(txn_time) OVER (PARTITION BY user_id ORDER BY txn_time) AS prev_txn_time
    FROM transactions
),
reactivation_points AS (
    SELECT
        user_id,
        txn_time AS reactivation_time
    FROM user_timeline
    WHERE prev_txn_time IS NOT NULL
      AND TIMESTAMPDIFF(DAY, prev_txn_time, txn_time) >= 90
)
SELECT
    rp.user_id,
    rp.reactivation_time,
    COUNT(DISTINCT t.txn_id) AS post_gap_txns
FROM reactivation_points AS rp
INNER JOIN transactions AS t
    ON rp.user_id = t.user_id
   AND t.txn_time >= rp.reactivation_time
GROUP BY rp.user_id, rp.reactivation_time
HAVING COUNT(DISTINCT t.txn_id) >= 15
ORDER BY post_gap_txns DESC;


-- =====================================================================
-- PATTERN 11 · VELOCITY SPIKE
-- Logic: Accounts whose peak monthly transaction count is >= 20 and
--        greater than 5x their 6-month average.
-- =====================================================================
WITH monthly_activity AS (
    SELECT
        user_id,
        DATE_FORMAT(txn_time, '%Y-%m') AS txn_month,
        COUNT(*) AS monthly_txns
    FROM transactions
    GROUP BY user_id, DATE_FORMAT(txn_time, '%Y-%m')
),
user_monthly_stats AS (
    SELECT
        user_id,
        MAX(monthly_txns) AS peak_month_txns,
        ROUND(SUM(monthly_txns) / 6.0, 2) AS avg_month_txns
    FROM monthly_activity
    GROUP BY user_id
)
SELECT
    user_id,
    peak_month_txns,
    avg_month_txns,
    ROUND(peak_month_txns / avg_month_txns, 2) AS spike_multiplier
FROM user_monthly_stats
WHERE peak_month_txns >= 20
  AND (peak_month_txns / avg_month_txns) > 5.0
ORDER BY spike_multiplier DESC;


-- =====================================================================
-- PATTERN 12 · GEOGRAPHIC IMPOSSIBILITY
-- Logic: Consecutive transactions in different cities within 60 minutes.
-- =====================================================================
WITH user_locations AS (
    SELECT
        user_id,
        city,
        txn_time,
        LAG(city) OVER (PARTITION BY user_id ORDER BY txn_time) AS prev_city,
        LAG(txn_time) OVER (PARTITION BY user_id ORDER BY txn_time) AS prev_txn_time
    FROM transactions
)
SELECT
    user_id,
    prev_city,
    city AS next_city,
    prev_txn_time,
    txn_time AS next_txn_time,
    TIMESTAMPDIFF(MINUTE, prev_txn_time, txn_time) AS minutes_apart
FROM user_locations
WHERE prev_city IS NOT NULL
  AND city <> prev_city
  AND TIMESTAMPDIFF(MINUTE, prev_txn_time, txn_time) <= 60
ORDER BY minutes_apart ASC, user_id ASC;