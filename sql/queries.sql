USE gym_management;

SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- 1. Attendance & Hours (December 2026, includes LEFT JOIN for inactive/zero-visit members)
SELECT
    m.member_id,
    m.full_name,
    m.status,
    COUNT(DISTINCT DATE(v.entry_time)) AS days_visited,
    ROUND(
        COALESCE(
            SUM(TIMESTAMPDIFF(MINUTE, v.entry_time, COALESCE(v.exit_time, NOW()))) / 60.0,
            0
        ),
        2
    ) AS total_hours_stayed
FROM members m
LEFT JOIN gym_visits v
    ON v.member_id = m.member_id
   AND v.entry_time >= '2026-12-01 00:00:00'
   AND v.entry_time < '2027-01-01 00:00:00'
GROUP BY m.member_id, m.full_name, m.status
ORDER BY m.member_id;

-- 2. Fee Compliance (evaluated against reference date 2026-12-16)
SELECT
    m.member_id,
    m.full_name,
    m.status AS account_status,
    mp.plan_name,
    p.payment_status,
    p.period_start,
    p.period_end,
    p.amount_paid,
    CASE
        WHEN p.payment_id IS NULL THEN 'No Payment Record'
        WHEN p.payment_status = 'paid'
             AND '2026-12-16' BETWEEN p.period_start AND p.period_end
            THEN 'Paid & Active for Period'
        WHEN p.payment_status = 'overdue' THEN 'Overdue'
        WHEN p.payment_status = 'pending' THEN 'Pending'
        ELSE 'Expired / Out of Period'
    END AS fee_standing
FROM members m
LEFT JOIN membership_payments p
    ON p.payment_id = (
        SELECT p2.payment_id
        FROM membership_payments p2
        WHERE p2.member_id = m.member_id
        ORDER BY p2.period_end DESC, p2.payment_id DESC
        LIMIT 1
    )
LEFT JOIN membership_plans mp
    ON mp.plan_id = p.plan_id
ORDER BY m.member_id;

-- 3. Operating Expenses by Category (December 2026)
SELECT
    ec.category_id,
    ec.category_name,
    COUNT(oe.expense_id) AS expense_count,
    ROUND(COALESCE(SUM(oe.amount), 0.00), 2) AS total_expenses
FROM expense_categories ec
LEFT JOIN operating_expenses oe
    ON oe.category_id = ec.category_id
   AND oe.expense_date >= '2026-12-01'
   AND oe.expense_date < '2027-01-01'
GROUP BY ec.category_id, ec.category_name
ORDER BY ec.category_id;

-- 4. Monthly Cash Flow (Collected Fees vs. Operating Expenses, December 2026)
SELECT
    '2026-12' AS month_period,
    ROUND(COALESCE(p.collected_fees, 0.00), 2) AS collected_fees,
    ROUND(COALESCE(e.total_expenses, 0.00), 2) AS total_expenses,
    ROUND(COALESCE(p.collected_fees, 0.00) - COALESCE(e.total_expenses, 0.00), 2) AS net_balance
FROM (
    SELECT SUM(amount_paid) AS collected_fees
    FROM membership_payments
    WHERE payment_status = 'paid'
      AND payment_date >= '2026-12-01'
      AND payment_date < '2027-01-01'
) p
CROSS JOIN (
    SELECT SUM(amount) AS total_expenses
    FROM operating_expenses
    WHERE expense_date >= '2026-12-01'
      AND expense_date < '2027-01-01'
) e;

-- 5. CRUD & Transactional Safety Verification
SELECT visit_id, member_id, entry_time, exit_time
FROM gym_visits
WHERE exit_time IS NULL;

UPDATE gym_visits
SET exit_time = '2026-12-16 19:30:00'
WHERE visit_id = 6;

START TRANSACTION;
INSERT INTO operating_expenses (category_id, amount, expense_date, vendor_or_payee, description)
VALUES (5, 25.00, '2026-12-18', 'Metro Berlin', 'Sanitizer refill test');
COMMIT;

SELECT visit_id, member_id, entry_time, exit_time
FROM gym_visits
WHERE visit_id = 6;

SELECT expense_id, category_id, amount, expense_date, description
FROM operating_expenses
ORDER BY expense_id DESC
LIMIT 2;

-- Optional cleanup after verification so December totals stay deterministic
-- DELETE FROM operating_expenses WHERE description = 'Sanitizer refill test';