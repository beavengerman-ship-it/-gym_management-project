CREATE DATABASE IF NOT EXISTS gym_management
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE gym_management;

SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- 1. Reference / Catalog Tables
CREATE TABLE IF NOT EXISTS membership_plans (
    plan_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    plan_name VARCHAR(60) NOT NULL UNIQUE,
    monthly_fee DECIMAL(10, 2) NOT NULL,
    billing_cycle_days INT UNSIGNED NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_plans_fee_positive CHECK (monthly_fee > 0),
    CONSTRAINT chk_plans_cycle_positive CHECK (billing_cycle_days > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS expense_categories (
    category_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(80) NOT NULL UNIQUE,
    description VARCHAR(255) NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Core Member Entity
CREATE TABLE IF NOT EXISTS members (
    member_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    plan_id INT UNSIGNED NOT NULL,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(30) NULL,
    join_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_members_plan
        FOREIGN KEY (plan_id) REFERENCES membership_plans (plan_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_members_status CHECK (status IN ('active', 'inactive', 'suspended'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Transactional / Fact Tables
CREATE TABLE IF NOT EXISTS membership_payments (
    payment_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    member_id INT UNSIGNED NOT NULL,
    plan_id INT UNSIGNED NOT NULL,
    amount_paid DECIMAL(10, 2) NOT NULL,
    payment_date DATE NOT NULL,
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    payment_status VARCHAR(20) NOT NULL,
    payment_method VARCHAR(20) NOT NULL DEFAULT 'card',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_payments_member
        FOREIGN KEY (member_id) REFERENCES members (member_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_payments_plan
        FOREIGN KEY (plan_id) REFERENCES membership_plans (plan_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_payments_amount_positive CHECK (amount_paid > 0),
    CONSTRAINT chk_payments_period_valid CHECK (period_end >= period_start),
    CONSTRAINT chk_payments_status CHECK (payment_status IN ('paid', 'pending', 'overdue', 'expired'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS gym_visits (
    visit_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    member_id INT UNSIGNED NOT NULL,
    entry_time DATETIME NOT NULL,
    exit_time DATETIME NULL,
    CONSTRAINT fk_visits_member
        FOREIGN KEY (member_id) REFERENCES members (member_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT chk_visits_exit_after_entry CHECK (exit_time IS NULL OR exit_time >= entry_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS operating_expenses (
    expense_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    category_id INT UNSIGNED NOT NULL,
    amount DECIMAL(10, 2) NOT NULL,
    expense_date DATE NOT NULL,
    vendor_or_payee VARCHAR(120) NULL,
    description VARCHAR(255) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_expenses_category
        FOREIGN KEY (category_id) REFERENCES expense_categories (category_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_expenses_amount_positive CHECK (amount > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Secondary Indexes
CREATE INDEX idx_members_plan
    ON members (plan_id);

CREATE INDEX idx_members_status
    ON members (status);

CREATE INDEX idx_payments_member_period
    ON membership_payments (member_id, period_start, period_end);

CREATE INDEX idx_payments_status
    ON membership_payments (payment_status);

CREATE INDEX idx_visits_member_entry
    ON gym_visits (member_id, entry_time);

CREATE INDEX idx_visits_entry_time
    ON gym_visits (entry_time);

CREATE INDEX idx_expenses_category_date
    ON operating_expenses (category_id, expense_date);

-- 5. Triggers to enforce visit timestamp validity
DELIMITER //

DROP TRIGGER IF EXISTS trg_gym_visits_before_insert//
CREATE TRIGGER trg_gym_visits_before_insert
BEFORE INSERT ON gym_visits
FOR EACH ROW
BEGIN
    IF NEW.exit_time IS NOT NULL AND NEW.exit_time < NEW.entry_time THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'exit_time cannot be earlier than entry_time';
    END IF;
END//

DROP TRIGGER IF EXISTS trg_gym_visits_before_update//
CREATE TRIGGER trg_gym_visits_before_update
BEFORE UPDATE ON gym_visits
FOR EACH ROW
BEGIN
    IF NEW.exit_time IS NOT NULL AND NEW.exit_time < NEW.entry_time THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'exit_time cannot be earlier than entry_time';
    END IF;
END//

DELIMITER ;
