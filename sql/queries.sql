USE gym_management;

SELECT 'membership_plans'    AS table_name, COUNT(*) AS row_count FROM membership_plans
UNION ALL SELECT 'expense_categories', COUNT(*) FROM expense_categories
UNION ALL SELECT 'members',             COUNT(*) FROM members
UNION ALL SELECT 'membership_payments', COUNT(*) FROM membership_payments
UNION ALL SELECT 'gym_visits',          COUNT(*) FROM gym_visits
UNION ALL SELECT 'operating_expenses',  COUNT(*) FROM operating_expenses;

SHOW TRIGGERS FROM gym_management;

SELECT
    TABLE_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    DELETE_RULE,
    UPDATE_RULE
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'gym_management'
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

SELECT
    m.member_id,
    m.full_name,
    mp.plan_name,
    COUNT(v.visit_id) AS completed_visits,
    ROUND(COALESCE(SUM(TIMESTAMPDIFF(MINUTE, v.entry_time, v.exit_time)), 0) / 60.0, 2) AS total_hours
FROM members m
JOIN membership_plans mp ON mp.plan_id = m.plan_id
LEFT JOIN gym_visits v ON v.member_id = m.member_id AND v.exit_time IS NOT NULL
GROUP BY m.member_id, m.full_name, mp.plan_name
ORDER BY total_hours DESC, m.member_id ASC;

SELECT
    visit_id,
    member_id,
    entry_time,
    exit_time
FROM gym_visits
WHERE exit_time IS NULL
ORDER BY entry_time ASC;

SELECT
    m.member_id,
    m.full_name,
    MAX(p.payment_date) AS last_payment_date,
    DATEDIFF('2026-12-16', MAX(p.payment_date)) AS days_since_last_payment,
    COALESCE(SUM(p.amount_paid), 0.00) AS total_paid_eur
FROM members m
LEFT JOIN membership_payments p ON p.member_id = m.member_id
GROUP BY m.member_id, m.full_name
ORDER BY m.member_id ASC;

SELECT
    ec.category_id,
    ec.category_name,
    COUNT(oe.expense_id) AS expense_count,
    COALESCE(SUM(oe.amount), 0.00) AS category_total_eur
FROM expense_categories ec
LEFT JOIN operating_expenses oe ON oe.category_id = ec.category_id
GROUP BY ec.category_id, ec.category_name
ORDER BY category_total_eur DESC, ec.category_id ASC;

SELECT
    COALESCE(f.collected_fees, 0.00)     AS collected_fees_eur,
    COALESCE(e.operating_expenses, 0.00) AS operating_expenses_eur,
    COALESCE(f.collected_fees, 0.00) - COALESCE(e.operating_expenses, 0.00) AS net_balance_eur
FROM
    (SELECT SUM(amount_paid) AS collected_fees
     FROM membership_payments
     WHERE payment_date >= '2026-12-01' AND payment_date < '2027-01-01') f
CROSS JOIN
    (SELECT SUM(amount) AS operating_expenses
     FROM operating_expenses
     WHERE expense_date >= '2026-12-01' AND expense_date < '2027-01-01') e;
