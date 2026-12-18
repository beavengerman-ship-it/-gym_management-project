USE gym_management;

SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- 1. Membership Plans (3 plans)
INSERT INTO membership_plans (plan_name, monthly_fee, billing_cycle_days, is_active) VALUES
    ('Off-Peak Monthly', 30.00, 30, TRUE),
    ('Standard Monthly', 45.00, 30, TRUE),
    ('All-Access Plus', 65.00, 30, TRUE);

-- 2. Expense Categories (5 categories)
INSERT INTO expense_categories (category_name, description) VALUES
    ('AC & Electricity', 'Air conditioning and electrical utility bills'),
    ('Water', 'Facility water supply and drainage'),
    ('Machine Maintenance', 'Gym equipment servicing and repairs'),
    ('Staff Salaries', 'Front-desk, trainer, and cleaning payroll'),
    ('Cleaning & Supplies', 'Sanitizers, towels, and hygiene consumables');

-- 3. Members (4 members)
INSERT INTO members (plan_id, full_name, email, phone, join_date, status) VALUES
    (3, 'Alex Mercer', 'alex.mercer@example.com', '+49 170 1110001', '2026-09-01', 'active'),
    (2, 'Priya Nair', 'priya.nair@example.com', '+49 170 1110002', '2026-10-15', 'active'),
    (2, 'Jonas Weber', 'jonas.weber@example.com', '+49 170 1110003', '2026-08-10', 'active'),
    (1, 'Sofia Rossi', 'sofia.rossi@example.com', '+49 170 1110004', '2026-07-20', 'inactive');

-- 4. Membership Payments (4 payment records matching report statuses & periods)
INSERT INTO membership_payments (
    member_id, plan_id, amount_paid, payment_date, period_start, period_end, payment_status, payment_method
) VALUES
    (1, 3, 65.00, '2026-12-01', '2026-12-01', '2026-12-31', 'paid', 'card'),
    (2, 2, 45.00, '2026-12-02', '2026-12-01', '2026-12-31', 'paid', 'sepa'),
    (3, 2, 45.00, '2026-10-01', '2026-10-01', '2026-10-31', 'overdue', 'card'),
    (4, 1, 30.00, '2026-11-01', '2026-11-01', '2026-11-30', 'paid', 'cash');

-- 5. Gym Visits (6 visits: same-day repeat on 2026-12-02, open visit NULL exit_time, zero visits for member 4)
INSERT INTO gym_visits (member_id, entry_time, exit_time) VALUES
    (1, '2026-12-02 08:00:00', '2026-12-02 09:30:00'),
    (1, '2026-12-02 17:15:00', '2026-12-02 19:30:00'),
    (2, '2026-12-03 10:00:00', '2026-12-03 12:00:00'),
    (2, '2026-12-08 18:00:00', '2026-12-08 19:30:00'),
    (3, '2026-12-04 07:30:00', '2026-12-04 08:45:00'),
    (3, '2026-12-05 16:00:00', NULL);

-- 6. Operating Expenses (6 rows: 5 for December totaling 3,555.00 + 1 November AC/electricity row of 580.00)
INSERT INTO operating_expenses (category_id, amount, expense_date, vendor_or_payee, description) VALUES
    (1, 580.00, '2026-11-05', 'Vattenfall Berlin', 'November electricity and AC'),
    (1, 620.00, '2026-12-05', 'Vattenfall Berlin', 'December electricity and AC'),
    (2, 145.00, '2026-12-06', 'Berliner Wasserbetriebe', 'December water bill'),
    (3, 280.00, '2026-12-09', 'GymTech Service', 'Treadmill and cable servicing'),
    (4, 2400.00, '2026-12-10', 'Gym Payroll', 'December staff salaries'),
    (5, 110.00, '2026-12-12', 'Metro Berlin', 'Disinfectant and paper rolls');
