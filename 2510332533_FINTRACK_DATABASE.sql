-- FinTrack complete database (Phase 3 schema + Phase 4 stored programs)
-- MySQL 8.0.16+. WARNING: drops and recreates the FinTrack tables.

-- FinTrack DBMS Phase 3
-- Based on the supplied Phase 1 case study and Phase 2 relational design.
-- Target: MySQL 8.0.16 or later (CHECK constraints are enforced).
-- Note: Current_Balance is calculated from Opening_Balance and transactions.
--       It is exposed through the account_balance_view rather than stored redundantly.

CREATE DATABASE IF NOT EXISTS FinTrackDB;
USE FinTrackDB;

SET FOREIGN_KEY_CHECKS = 0;
DROP VIEW IF EXISTS account_balance_view;
DROP TABLE IF EXISTS BUDGET_ALERT;
DROP TABLE IF EXISTS TRANSACTION_TAG_MAP;
DROP TABLE IF EXISTS TRANSACTION_TAG;
DROP TABLE IF EXISTS RECURRING_TRANSACTION;
DROP TABLE IF EXISTS BUDGET_ITEM;
DROP TABLE IF EXISTS BUDGET;
DROP TABLE IF EXISTS `TRANSACTION`;
DROP TABLE IF EXISTS CATEGORY;
DROP TABLE IF EXISTS FINANCIAL_ACCOUNT;
DROP TABLE IF EXISTS `USER`;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE `USER` (
    User_ID INT AUTO_INCREMENT PRIMARY KEY,
    Full_Name VARCHAR(120) NOT NULL,
    Email VARCHAR(254) NOT NULL UNIQUE,
    Password_Hash VARCHAR(255) NOT NULL,
    Currency CHAR(3) NOT NULL DEFAULT 'INR',
    Created_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status ENUM('Active','Suspended','Closed') NOT NULL DEFAULT 'Active'
) ENGINE=InnoDB;

CREATE TABLE FINANCIAL_ACCOUNT (
    Account_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Account_Name VARCHAR(100) NOT NULL,
    Account_Type ENUM('Cash','Bank','Credit Card','Wallet') NOT NULL,
    Opening_Balance DECIMAL(12,2) NOT NULL DEFAULT 0,
    Institution_Name VARCHAR(120) NULL,
    Created_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status ENUM('Active','Inactive','Closed') NOT NULL DEFAULT 'Active',
    CONSTRAINT fk_account_user FOREIGN KEY (User_ID)
        REFERENCES `USER`(User_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_account_opening_balance CHECK (Opening_Balance >= 0)
) ENGINE=InnoDB;

CREATE TABLE CATEGORY (
    Category_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Category_Name VARCHAR(100) NOT NULL,
    Category_Type ENUM('Income','Expense') NOT NULL,

    Description VARCHAR(255) NULL,
    Parent_Category_ID INT NULL,
    Status ENUM('Active','Inactive') NOT NULL DEFAULT 'Active',
    CONSTRAINT uq_category_user_name UNIQUE (User_ID, Category_Name),
    CONSTRAINT fk_category_user FOREIGN KEY (User_ID)
        REFERENCES `USER`(User_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_category_parent FOREIGN KEY (Parent_Category_ID)
        REFERENCES CATEGORY(Category_ID) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE `TRANSACTION` (
    Transaction_ID INT AUTO_INCREMENT PRIMARY KEY,
    Account_ID INT NOT NULL,
    Category_ID INT NULL,
    Transaction_Date DATE NOT NULL,
    Amount DECIMAL(12,2) NOT NULL,
    Transaction_Type ENUM('Income','Expense','Transfer') NOT NULL,
    Payee VARCHAR(120) NULL,
    Description VARCHAR(255) NULL,
    Reference_No VARCHAR(100) NULL,
    Created_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status ENUM('Active','Deleted','Pending') NOT NULL DEFAULT 'Active',
    CONSTRAINT fk_transaction_account FOREIGN KEY (Account_ID)
        REFERENCES FINANCIAL_ACCOUNT(Account_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_transaction_category FOREIGN KEY (Category_ID)
        REFERENCES CATEGORY(Category_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_transaction_amount CHECK (Amount > 0)
) ENGINE=InnoDB;

CREATE TABLE BUDGET (
    Budget_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Budget_Name VARCHAR(120) NOT NULL,
    Period_Start DATE NOT NULL,
    Period_End DATE NOT NULL,
    Total_Limit DECIMAL(12,2) NOT NULL,
    Status ENUM('Active','Inactive','Completed') NOT NULL DEFAULT 'Active',
    CONSTRAINT fk_budget_user FOREIGN KEY (User_ID)
        REFERENCES `USER`(User_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_budget_limit CHECK (Total_Limit >= 0),
    CONSTRAINT chk_budget_period CHECK (Period_End >= Period_Start)
) ENGINE=InnoDB;

CREATE TABLE BUDGET_ITEM (
    Budget_Item_ID INT AUTO_INCREMENT PRIMARY KEY,
    Budget_ID INT NOT NULL,
    Category_ID INT NOT NULL,
    Planned_Amount DECIMAL(12,2) NOT NULL,
    Alert_Threshold DECIMAL(5,2) NOT NULL DEFAULT 80.00,
    CONSTRAINT uq_budget_category UNIQUE (Budget_ID, Category_ID),
    CONSTRAINT fk_budget_item_budget FOREIGN KEY (Budget_ID)
        REFERENCES BUDGET(Budget_ID) ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT fk_budget_item_category FOREIGN KEY (Category_ID)
        REFERENCES CATEGORY(Category_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_planned_amount CHECK (Planned_Amount >= 0),
    CONSTRAINT chk_alert_threshold CHECK (Alert_Threshold >= 0 AND Alert_Threshold <= 100)
) ENGINE=InnoDB;

CREATE TABLE RECURRING_TRANSACTION (
    Recurring_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Account_ID INT NOT NULL,
    Category_ID INT NULL,
    Transaction_Type ENUM('Income','Expense','Transfer') NOT NULL,
    Amount DECIMAL(12,2) NOT NULL,
    Frequency ENUM('Daily','Weekly','Monthly','Yearly') NOT NULL,
    Start_Date DATE NOT NULL,
    End_Date DATE NULL,
    Next_Run_Date DATE NOT NULL,
    Status ENUM('Active','Paused','Completed','Cancelled') NOT NULL DEFAULT 'Active',
    CONSTRAINT fk_recurring_user FOREIGN KEY (User_ID)
        REFERENCES `USER`(User_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_recurring_account FOREIGN KEY (Account_ID)
        REFERENCES FINANCIAL_ACCOUNT(Account_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_recurring_category FOREIGN KEY (Category_ID)
        REFERENCES CATEGORY(Category_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_recurring_amount CHECK (Amount > 0),
    CONSTRAINT chk_recurring_dates CHECK (End_Date IS NULL OR End_Date >= Start_Date)
) ENGINE=InnoDB;

CREATE TABLE TRANSACTION_TAG (
    Tag_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Tag_Name VARCHAR(80) NOT NULL,
    Description VARCHAR(255) NULL,
    Created_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status ENUM('Active','Inactive') NOT NULL DEFAULT 'Active',
    CONSTRAINT uq_tag_user_name UNIQUE (User_ID, Tag_Name),
    CONSTRAINT fk_tag_user FOREIGN KEY (User_ID)
        REFERENCES `USER`(User_ID) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE TRANSACTION_TAG_MAP (
    Map_ID INT AUTO_INCREMENT PRIMARY KEY,
    Transaction_ID INT NOT NULL,
    Tag_ID INT NOT NULL,
    Assigned_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_transaction_tag_pair UNIQUE (Transaction_ID, Tag_ID),
    CONSTRAINT fk_tagmap_transaction FOREIGN KEY (Transaction_ID)
        REFERENCES `TRANSACTION`(Transaction_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_tagmap_tag FOREIGN KEY (Tag_ID)
        REFERENCES TRANSACTION_TAG(Tag_ID) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE BUDGET_ALERT (
    Alert_ID INT AUTO_INCREMENT PRIMARY KEY,
    Budget_ID INT NOT NULL,
    Category_ID INT NULL,
    Alert_Type ENUM('Threshold','LimitReached','Overspending') NOT NULL,
    Threshold_Value DECIMAL(5,2) NULL,
    Alert_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Message VARCHAR(255) NOT NULL,
    Status ENUM('Unread','Read','Dismissed') NOT NULL DEFAULT 'Unread',
    CONSTRAINT fk_alert_budget FOREIGN KEY (Budget_ID)
        REFERENCES BUDGET(Budget_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_alert_category FOREIGN KEY (Category_ID)
        REFERENCES CATEGORY(Category_ID) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Illustrative records. These values are for testing, not business-rule evidence.
INSERT INTO `USER` (User_ID, Full_Name, Email, Password_Hash, Currency)
VALUES
(1,'Aarav Sharma','aarav@example.com','hash_demo_1','INR'),
(2,'Meera Kaur','meera@example.com','hash_demo_2','INR');

INSERT INTO FINANCIAL_ACCOUNT
(Account_ID,User_ID,Account_Name,Account_Type,Opening_Balance,Institution_Name)
VALUES
(1,1,'Salary Account','Bank',25000.00,'Example Bank'),
(2,1,'Cash Wallet','Cash',1500.00,NULL),
(3,2,'Savings Account','Bank',40000.00,'Sample Bank');

INSERT INTO CATEGORY
(Category_ID,User_ID,Category_Name,Category_Type,Description)
VALUES
(1,1,'Food','Expense','Food and groceries'),
(2,1,'Salary','Income','Monthly salary'),
(3,2,'Travel','Expense','Travel expenses');

INSERT INTO `TRANSACTION`
(Transaction_ID,Account_ID,Category_ID,Transaction_Date,Amount,Transaction_Type,Payee,Description)
VALUES
(1,1,2,'2026-10-01',50000.00,'Income','Employer','Monthly salary'),
(2,1,1,'2026-10-03',1200.00,'Expense','Grocery Store','Weekly groceries'),
(3,2,1,'2026-10-05',250.00,'Expense','Cafe','Snacks');

INSERT INTO BUDGET
(Budget_ID,User_ID,Budget_Name,Period_Start,Period_End,Total_Limit)
VALUES
(1,1,'October Monthly Budget','2026-10-01','2026-10-31',15000.00),
(2,2,'Travel Plan','2026-10-01','2026-10-31',10000.00);

INSERT INTO BUDGET_ITEM
(Budget_Item_ID,Budget_ID,Category_ID,Planned_Amount,Alert_Threshold)
VALUES
(1,1,1,8000.00,80.00),

(2,2,3,10000.00,75.00);

INSERT INTO RECURRING_TRANSACTION
(Recurring_ID,User_ID,Account_ID,Category_ID,Transaction_Type,Amount,Frequency,Start_Date,End_Date,
Next_Run_Date)
VALUES
(1,1,1,2,'Income',50000.00,'Monthly','2026-10-01',NULL,'2026-11-01'),
(2,1,1,1,'Expense',2000.00,'Monthly','2026-10-05',NULL,'2026-11-05');

INSERT INTO TRANSACTION_TAG
(Tag_ID,User_ID,Tag_Name,Description)
VALUES
(1,1,'Essential','Essential spending'),
(2,1,'October','October transactions');

INSERT INTO TRANSACTION_TAG_MAP (Map_ID,Transaction_ID,Tag_ID)
VALUES (1,2,1),(2,2,2),(3,3,1);

INSERT INTO BUDGET_ALERT
(Alert_ID,Budget_ID,Category_ID,Alert_Type,Threshold_Value,Message)
VALUES
(1,1,1,'Threshold',80.00,'Food budget reached 80 percent'),
(2,2,3,'LimitReached',100.00,'Travel budget limit reached');

-- Derived account balance. Transfers are excluded here because the supplied
-- Phase 1 scope excludes actual money movement between accounts.
CREATE OR REPLACE VIEW account_balance_view AS
SELECT
    fa.Account_ID,
    fa.User_ID,
    fa.Account_Name,
    fa.Opening_Balance +
       COALESCE(SUM(
         CASE
           WHEN t.Transaction_Type = 'Income' AND t.Status <> 'Deleted' THEN t.Amount
           WHEN t.Transaction_Type = 'Expense' AND t.Status <> 'Deleted' THEN -t.Amount
           ELSE 0
         END
       ),0) AS Current_Balance
FROM FINANCIAL_ACCOUNT fa
LEFT JOIN `TRANSACTION` t ON t.Account_ID = fa.Account_ID
GROUP BY fa.Account_ID, fa.User_ID, fa.Account_Name, fa.Opening_Balance;


DROP FUNCTION IF EXISTS fn_account_balance;
DELIMITER $$
CREATE FUNCTION fn_account_balance(p_account_id INT)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_opening DECIMAL(12,2);
    DECLARE v_net     DECIMAL(12,2);
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'fn_account_balance: account does not exist';
    IF p_account_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'fn_account_balance: Account_ID cannot be NULL';
    END IF;
    SELECT Opening_Balance INTO v_opening
    FROM FINANCIAL_ACCOUNT WHERE Account_ID = p_account_id;
    SELECT COALESCE(SUM(CASE
               WHEN Transaction_Type = 'Income' THEN Amount
               WHEN Transaction_Type = 'Expense' THEN -Amount
               ELSE 0 END), 0)
    INTO v_net
    FROM `TRANSACTION`
    WHERE Account_ID = p_account_id AND Status <> 'Deleted';
    RETURN v_opening + v_net;
END$$
DELIMITER ;

DROP FUNCTION IF EXISTS fn_budget_category_spent;
DELIMITER $$
CREATE FUNCTION fn_budget_category_spent(p_budget_id INT, p_category_id INT)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_user INT;
    DECLARE v_start DATE;
    DECLARE v_end   DATE;
    DECLARE v_spent DECIMAL(12,2);
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'fn_budget_category_spent: budget does not exist';
    IF p_budget_id IS NULL OR p_category_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'fn_budget_category_spent: parameters cannot be NULL';
    END IF;
    SELECT User_ID, Period_Start, Period_End INTO v_user, v_start, v_end
    FROM BUDGET WHERE Budget_ID = p_budget_id;
    SELECT COALESCE(SUM(t.Amount), 0) INTO v_spent
    FROM `TRANSACTION` t
    JOIN FINANCIAL_ACCOUNT a ON a.Account_ID = t.Account_ID
    JOIN CATEGORY c          ON c.Category_ID = t.Category_ID
    WHERE a.User_ID = v_user
      AND t.Transaction_Type = 'Expense'
      AND t.Status <> 'Deleted'
      AND t.Transaction_Date BETWEEN v_start AND v_end
      AND (c.Category_ID = p_category_id OR c.Parent_Category_ID = p_category_id);
    RETURN v_spent;
END$$
DELIMITER ;

DROP TRIGGER IF EXISTS trg_transaction_before_insert;
DELIMITER $$
CREATE TRIGGER trg_transaction_before_insert
BEFORE INSERT ON `TRANSACTION`
FOR EACH ROW
BEGIN
    DECLARE v_acc_user   INT;
    DECLARE v_acc_status VARCHAR(10);
    DECLARE v_cat_user   INT;
    DECLARE v_cat_type   VARCHAR(10);
    DECLARE v_cat_status VARCHAR(10);
    SELECT User_ID, Status INTO v_acc_user, v_acc_status
    FROM FINANCIAL_ACCOUNT WHERE Account_ID = NEW.Account_ID;
    IF v_acc_user IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction rejected: account does not exist';
    END IF;
    IF v_acc_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction rejected: account is not Active';
    END IF;
    IF NEW.Transaction_Type IN ('Income','Expense') AND NEW.Category_ID IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transaction rejected: Income/Expense requires a category';
    END IF;
    IF NEW.Category_ID IS NOT NULL THEN
        SELECT User_ID, Category_Type, Status INTO v_cat_user, v_cat_type, v_cat_status
        FROM CATEGORY WHERE Category_ID = NEW.Category_ID;
        IF v_cat_user IS NULL OR v_cat_user <> v_acc_user THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Transaction rejected: category belongs to a different user';
        END IF;
        IF v_cat_status <> 'Active' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction rejected: category is Inactive';
        END IF;
        IF NEW.Transaction_Type <> 'Transfer' AND v_cat_type <> NEW.Transaction_Type THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Transaction rejected: category type does not match transaction type';
        END IF;
    END IF;
    SET NEW.Payee = NULLIF(TRIM(NEW.Payee), '');    -- automatic clean-up
END$$
DELIMITER ;

DROP TRIGGER IF EXISTS trg_transaction_before_update;
DELIMITER $$
CREATE TRIGGER trg_transaction_before_update
BEFORE UPDATE ON `TRANSACTION`
FOR EACH ROW
BEGIN
    DECLARE v_acc_user INT;
    DECLARE v_cat_user INT;
    DECLARE v_cat_type VARCHAR(10);
    IF OLD.Status = 'Deleted' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Update rejected: a Deleted transaction cannot be modified';
    END IF;
    IF NEW.Account_ID <> OLD.Account_ID THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Update rejected: a transaction cannot be moved to another account';
    END IF;
    IF NEW.Transaction_Type IN ('Income','Expense') AND NEW.Category_ID IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Update rejected: Income/Expense requires a category';
    END IF;
    IF NEW.Category_ID IS NOT NULL
       AND (NOT (NEW.Category_ID <=> OLD.Category_ID)
            OR NEW.Transaction_Type <> OLD.Transaction_Type) THEN
        SELECT User_ID INTO v_acc_user FROM FINANCIAL_ACCOUNT WHERE Account_ID = NEW.Account_ID;
        SELECT User_ID, Category_Type INTO v_cat_user, v_cat_type
        FROM CATEGORY WHERE Category_ID = NEW.Category_ID;
        IF v_cat_user IS NULL OR v_cat_user <> v_acc_user THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Update rejected: category belongs to a different user';
        END IF;
        IF NEW.Transaction_Type <> 'Transfer' AND v_cat_type <> NEW.Transaction_Type THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Update rejected: category type does not match transaction type';
        END IF;
    END IF;
    IF NEW.Status = 'Deleted' AND OLD.Status <> 'Deleted' THEN       -- automatic audit stamp
        SET NEW.Description = LEFT(CONCAT(COALESCE(OLD.Description, ''),
                                          ' [Deleted on ', CURDATE(), ']'), 255);
    END IF;
END$$
DELIMITER ;

DROP PROCEDURE IF EXISTS sp_add_transaction;
DELIMITER $$
CREATE PROCEDURE sp_add_transaction(
    IN p_account_id INT,
    IN p_category_id INT,
    IN p_date DATE,
    IN p_amount DECIMAL(12,2),
    IN p_type VARCHAR(10),
    IN p_payee VARCHAR(120),
    IN p_description VARCHAR(255),
    OUT p_transaction_id INT,
    OUT p_message VARCHAR(255))
BEGIN
    DECLARE v_errno INT DEFAULT 0;
    DECLARE v_text VARCHAR(255);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
         GET DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO, v_text = MESSAGE_TEXT;
         ROLLBACK;
         SET p_transaction_id = NULL;
         SET p_message = CONCAT('FAILED [', v_errno, '] ', v_text);
    END;
    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must be greater than zero';
    END IF;
    IF p_type NOT IN ('Income','Expense','Transfer') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transaction type must be Income, Expense or Transfer';
    END IF;
    START TRANSACTION;
        INSERT INTO `TRANSACTION`
            (Account_ID, Category_ID, Transaction_Date, Amount, Transaction_Type,
             Payee, Description)
        VALUES
            (p_account_id, p_category_id, p_date, p_amount, p_type, p_payee, p_description);
        SET p_transaction_id = LAST_INSERT_ID();
    COMMIT;
    SET p_message = CONCAT('SUCCESS: transaction ', p_transaction_id,
                           ' recorded. New balance = ', fn_account_balance(p_account_id));
END$$
DELIMITER ;

DROP PROCEDURE IF EXISTS sp_monthly_summary;
DELIMITER $$
CREATE PROCEDURE sp_monthly_summary(
    IN p_user_id INT,
    IN p_year INT,
    IN p_month INT,
    OUT p_total_income DECIMAL(12,2),
    OUT p_total_expense DECIMAL(12,2),
    OUT p_net_savings   DECIMAL(12,2))
BEGIN
    DECLARE v_start DATE;
    DECLARE v_end   DATE;
    DECLARE v_cnt   INT DEFAULT 0;
    DECLARE v_errno INT DEFAULT 0;
    DECLARE v_text VARCHAR(255);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
         GET DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO, v_text = MESSAGE_TEXT;
         SET p_total_income = NULL, p_total_expense = NULL, p_net_savings = NULL;
         SELECT CONCAT('FAILED [', v_errno, '] ', v_text) AS Result;
    END;
    IF p_month NOT BETWEEN 1 AND 12 OR p_year NOT BETWEEN 2000 AND 2100 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid year or month';
    END IF;
    SELECT COUNT(*) INTO v_cnt FROM `USER` WHERE User_ID = p_user_id;
    IF v_cnt = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User does not exist';
    END IF;
    SET v_start = MAKEDATE(p_year, 1) + INTERVAL (p_month - 1) MONTH;
    SET v_end   = LAST_DAY(v_start);
    SELECT COALESCE(SUM(CASE WHEN t.Transaction_Type = 'Income' THEN t.Amount END), 0),
           COALESCE(SUM(CASE WHEN t.Transaction_Type = 'Expense' THEN t.Amount END), 0)
    INTO p_total_income, p_total_expense
    FROM `TRANSACTION` t
    JOIN FINANCIAL_ACCOUNT a ON a.Account_ID = t.Account_ID
    WHERE a.User_ID = p_user_id AND t.Status <> 'Deleted'
      AND t.Transaction_Date BETWEEN v_start AND v_end;
    SET p_net_savings = p_total_income - p_total_expense;
    SELECT c.Category_Name,
           SUM(t.Amount) AS Spent,
           ROUND(100 * SUM(t.Amount) / NULLIF(p_total_expense, 0), 2) AS Share_Percent
    FROM `TRANSACTION` t
    JOIN FINANCIAL_ACCOUNT a ON a.Account_ID = t.Account_ID
    JOIN CATEGORY c          ON c.Category_ID = t.Category_ID
    WHERE a.User_ID = p_user_id AND t.Transaction_Type = 'Expense' AND t.Status <> 'Deleted'
      AND t.Transaction_Date BETWEEN v_start AND v_end
    GROUP BY c.Category_ID, c.Category_Name
    ORDER BY Spent DESC;
END$$
DELIMITER ;

 DROP PROCEDURE IF EXISTS sp_generate_budget_alerts;
 DELIMITER $$
 CREATE PROCEDURE sp_generate_budget_alerts(IN p_budget_id INT, OUT p_alerts_created INT)
 BEGIN
     DECLARE v_done    INT DEFAULT 0;
     DECLARE v_cnt     INT DEFAULT 0;
     DECLARE v_cat     INT;
     DECLARE v_cat_name VARCHAR(100);
     DECLARE v_planned DECIMAL(12,2);
     DECLARE v_thr     DECIMAL(5,2);
     DECLARE v_spent   DECIMAL(12,2);
     DECLARE v_pct     DECIMAL(7,2);
     DECLARE v_type    VARCHAR(20);
     DECLARE v_errno   INT DEFAULT 0;
     DECLARE v_text    VARCHAR(255);
     DECLARE cur_items CURSOR FOR
         SELECT bi.Category_ID, c.Category_Name, bi.Planned_Amount, bi.Alert_Threshold
         FROM BUDGET_ITEM bi
         JOIN CATEGORY c ON c.Category_ID = bi.Category_ID
         WHERE bi.Budget_ID = p_budget_id
         ORDER BY bi.Budget_Item_ID;
     DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
     DECLARE EXIT HANDLER FOR SQLEXCEPTION
     BEGIN
          GET DIAGNOSTICS CONDITION 1 v_errno = MYSQL_ERRNO, v_text = MESSAGE_TEXT;
          ROLLBACK;
          SET p_alerts_created = -1;
          SELECT CONCAT('FAILED [', v_errno, '] ', v_text) AS Result;
     END;
     SET p_alerts_created = 0;
     SELECT COUNT(*) INTO v_cnt FROM BUDGET WHERE Budget_ID = p_budget_id;
     IF v_cnt = 0 THEN
         SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Budget does not exist';
     END IF;
     START TRANSACTION;
     OPEN cur_items;
     item_loop: LOOP
         FETCH cur_items INTO v_cat, v_cat_name, v_planned, v_thr;
         IF v_done = 1 THEN
             LEAVE item_loop;
         END IF;
           SET v_spent = fn_budget_category_spent(p_budget_id, v_cat);
           SET v_pct = LEAST(999.99, CASE WHEN v_planned > 0 THEN ROUND(100 * v_spent / v_planned, 2)
                                          WHEN v_spent > 0   THEN 100 ELSE 0 END);
         SET v_type = NULL;
         IF v_spent > v_planned THEN
             SET v_type = 'Overspending';
         ELSEIF v_planned > 0 AND v_spent = v_planned THEN
             SET v_type = 'LimitReached';
         ELSEIF v_planned > 0 AND v_pct >= v_thr THEN
             SET v_type = 'Threshold';
         END IF;
        IF v_type IS NOT NULL AND NOT EXISTS (
                SELECT 1 FROM BUDGET_ALERT
                WHERE Budget_ID = p_budget_id AND Category_ID = v_cat
                  AND Alert_Type = v_type AND Status = 'Unread') THEN
            INSERT INTO BUDGET_ALERT (Budget_ID, Category_ID, Alert_Type, Threshold_Value, Message)
            VALUES (p_budget_id, v_cat, v_type,
                     CASE WHEN v_type = 'Threshold' THEN v_thr ELSE 100.00 END,
                     CONCAT(v_cat_name, ' budget at ', v_pct, ' percent (spent ', v_spent,
                            ' of ', v_planned, ')'));
            SET p_alerts_created = p_alerts_created + 1;
        END IF;
    END LOOP;
    CLOSE cur_items;
    COMMIT;
END$$
DELIMITER ;

 DROP PROCEDURE IF EXISTS sp_process_recurring_transactions;
 DELIMITER $$
 CREATE PROCEDURE sp_process_recurring_transactions(
     IN p_run_date DATE,
     OUT p_created INT,
     OUT p_failed INT)
 BEGIN
     DECLARE v_done INT DEFAULT 0;
     DECLARE v_id    INT;
     DECLARE v_acc   INT;
     DECLARE v_cat   INT;
     DECLARE v_type VARCHAR(10);
     DECLARE v_amt   DECIMAL(12,2);
     DECLARE v_freq VARCHAR(10);
     DECLARE v_next DATE;
     DECLARE v_end   DATE;
     DECLARE v_row   INT DEFAULT 0;
     DECLARE cur_due CURSOR FOR
         SELECT Recurring_ID, Account_ID, Category_ID, Transaction_Type, Amount,
                Frequency, Next_Run_Date, End_Date
         FROM RECURRING_TRANSACTION
         WHERE Status = 'Active' AND Transaction_Type <> 'Transfer'
           AND Next_Run_Date <= p_run_date
         ORDER BY Recurring_ID;
     DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
     SET p_created = 0, p_failed = 0;
     IF p_run_date IS NULL THEN
         SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Run date cannot be NULL';
     END IF;
     START TRANSACTION;
     OPEN cur_due;
     due_loop: LOOP
         FETCH cur_due INTO v_id, v_acc, v_cat, v_type, v_amt, v_freq, v_next, v_end;
         IF v_done = 1 THEN
             LEAVE due_loop;
         END IF;
           SAVEPOINT sp_row;
           row_block: BEGIN
               DECLARE EXIT HANDLER FOR SQLEXCEPTION
               BEGIN
                   ROLLBACK TO SAVEPOINT sp_row;     -- undo only this rule's rows
                   SET p_failed = p_failed + 1;
               END;
               SET v_row = 0;
               WHILE v_next <= p_run_date AND (v_end IS NULL OR v_next <= v_end) DO
                   INSERT INTO `TRANSACTION`
                       (Account_ID, Category_ID, Transaction_Date, Amount, Transaction_Type, Payee, Description)
                   VALUES (v_acc, v_cat, v_next, v_amt, v_type, 'Recurring',
                          CONCAT('Auto-generated from recurring rule ', v_id));
                  SET v_row = v_row + 1;
                  SET v_next = CASE v_freq
                                   WHEN 'Daily'   THEN DATE_ADD(v_next, INTERVAL 1 DAY)
                                   WHEN 'Weekly' THEN DATE_ADD(v_next, INTERVAL 1 WEEK)
                                   WHEN 'Monthly' THEN DATE_ADD(v_next, INTERVAL 1 MONTH)
                                   ELSE                DATE_ADD(v_next, INTERVAL 1 YEAR) END;
              END WHILE;
            UPDATE RECURRING_TRANSACTION
            SET Next_Run_Date = v_next,
                Status = IF(v_end IS NOT NULL AND v_next > v_end, 'Completed', 'Active')
            WHERE Recurring_ID = v_id;
            SET p_created = p_created + v_row;      -- counted only after the rule succeeds
        END row_block;
    END LOOP;
    CLOSE cur_due;
    COMMIT;
END$$
DELIMITER ;

-- ===== INDEXING =====
CREATE INDEX idx_txn_account_date ON `TRANSACTION` (Account_ID, Transaction_Date);
CREATE INDEX idx_txn_category_date ON `TRANSACTION` (Category_ID, Transaction_Date);
CREATE INDEX idx_recurring_due ON RECURRING_TRANSACTION (Status, Next_Run_Date);

-- ===== STORED PROGRAM DEMONSTRATIONS =====


-- ===== fn_account_balance =====
 -- Test 1 – balance of all accounts
 SELECT Account_ID, Account_Name, Opening_Balance, fn_account_balance(Account_ID) AS Calculated_Balance FROM
     FINANCIAL_ACCOUNT ORDER BY Account_ID;

-- Expected ERROR 1644: remove the leading "--" and run alone
--  -- Test 2 – exception: account 999 does not exist
-- 
-- SELECT fn_account_balance(999) AS Balance;

-- Test 3 – cross-check: the function and account_balance_view agree
SELECT a.Account_ID, fn_account_balance(a.Account_ID) AS Function_Balance, v.Current_Balance AS View_Balance
    FROM FINANCIAL_ACCOUNT a JOIN account_balance_view v ON v.Account_ID=a.Account_ID;

-- ===== fn_budget_category_spent =====
-- Test 1 – spending of the Food and Travel allocations
SELECT fn_budget_category_spent(1,1) AS Food_Spent_In_October_Budget, fn_budget_category_spent(2,3) AS
    Travel_Spent;

-- Test 2 – exception: budget 99 does not exist
-- Expected ERROR 1644: remove the leading "--" and run alone
-- SELECT fn_budget_category_spent(99,1) AS Spent;

-- ===== trg_transaction_before_insert =====
-- Test 1 – valid insert; the Payee '   Fresh Mart    ' is trimmed automatically
INSERT INTO `TRANSACTION` (Account_ID,Category_ID,Transaction_Date,Amount,Transaction_Type,Payee,Description)
    VALUES (1,1,'2026-10-10',300.00,'Expense','    Fresh Mart   ','Vegetables');
SELECT Transaction_ID, Account_ID, Category_ID, Amount, Transaction_Type, CONCAT('[',Payee,']') AS
    Payee_After_Trim FROM `TRANSACTION` WHERE Transaction_ID=4;

-- Test 2 – category of another user (Travel belongs to user 2)
-- Expected ERROR 1644: remove the leading "--" and run alone
-- INSERT INTO `TRANSACTION` (Account_ID,Category_ID,Transaction_Date,Amount,Transaction_Type) VALUES
--     (1,3,'2026-10-11',500.00,'Expense');

-- Test 3 – Income category used on an Expense
-- Expected ERROR 1644: remove the leading "--" and run alone
-- INSERT INTO `TRANSACTION` (Account_ID,Category_ID,Transaction_Date,Amount,Transaction_Type) VALUES
--     (1,2,'2026-10-11',500.00,'Expense');

-- Test 4 – Expense without a category
-- Expected ERROR 1644: remove the leading "--" and run alone
-- INSERT INTO `TRANSACTION` (Account_ID,Category_ID,Transaction_Date,Amount,Transaction_Type) VALUES
--     (1,NULL,'2026-10-11',500.00,'Expense');

-- ===== trg_transaction_before_update =====
-- Test 1 – harmless edit (description) is allowed
UPDATE `TRANSACTION` SET Description='Weekly snacks and coffee' WHERE Transaction_ID=3;
SELECT Transaction_ID, Description, Status FROM `TRANSACTION` WHERE Transaction_ID=3;

-- Test 2 – moving transaction 4 to another account is rejected
-- Expected ERROR 1644: remove the leading "--" and run alone
-- UPDATE `TRANSACTION` SET Account_ID=2 WHERE Transaction_ID=4;

-- Test 3 – changing to an Income category on an Expense is rejected
-- Expected ERROR 1644: remove the leading "--" and run alone
-- UPDATE `TRANSACTION` SET Category_ID=2 WHERE Transaction_ID=4;

-- Test 4 – soft delete: Status becomes Deleted and the Description is stamped automatically
UPDATE `TRANSACTION` SET Status='Deleted' WHERE Transaction_ID=4;
SELECT Transaction_ID, Description, Status FROM `TRANSACTION` WHERE Transaction_ID=4;

-- Test 5 – trying to modify (restore) the Deleted transaction is rejected
-- Expected ERROR 1644: remove the leading "--" and run alone
-- UPDATE `TRANSACTION` SET Status='Active' WHERE Transaction_ID=4;

-- ===== sp_add_transaction =====
-- Test 1 – valid expense of Rs. 5000 on Food: success message with new balance
CALL sp_add_transaction(1,1,'2026-10-15',5000.00,'Expense','Big Bazaar','Monthly stock-up',@id,@msg);
SELECT @id AS New_Transaction_ID, @msg AS Message;

-- Test 2 – category belonging to another user: rolled back, no id returned
CALL sp_add_transaction(1,3,'2026-10-16',400.00,'Expense','Taxi','Wrong user category',@id,@msg);
SELECT @id AS New_Transaction_ID, @msg AS Message;

-- Test 3 – negative amount: rejected before any insert
CALL sp_add_transaction(1,1,'2026-10-16',-50.00,'Expense','Shop','Negative amount',@id,@msg);
SELECT @id AS New_Transaction_ID, @msg AS Message;

-- Resulting TRANSACTION table (only the valid row, number 5, was added; row 4 is the soft-deleted row from the trigger tests)
SELECT Transaction_ID, Account_ID, Category_ID, Transaction_Date, Amount, Transaction_Type, Status FROM
    `TRANSACTION` ORDER BY Transaction_ID;

-- ===== sp_monthly_summary =====
-- Test 1 – October 2026 summary of user 1 (result set plus OUT values)
CALL sp_monthly_summary(1,2026,10,@inc,@exp,@net);
SELECT @inc AS Total_Income, @exp AS Total_Expense, @net AS Net_Savings;

-- Test 2 – invalid month (13): OUT values become NULL
CALL sp_monthly_summary(1,2026,13,@inc,@exp,@net);
SELECT @inc AS Total_Income, @exp AS Total_Expense, @net AS Net_Savings;

-- Test 3 – user 77 does not exist
CALL sp_monthly_summary(77,2026,10,@inc,@exp,@net);

-- ===== sp_generate_budget_alerts =====
-- Before the run: planned amount versus actual spending (uses fn_budget_category_spent)
SELECT bi.Budget_ID, c.Category_Name, bi.Planned_Amount, bi.Alert_Threshold,
    fn_budget_category_spent(bi.Budget_ID,bi.Category_ID) AS Spent FROM BUDGET_ITEM bi JOIN CATEGORY c ON
    c.Category_ID=bi.Category_ID;

-- Mark the two sample alerts as Read, otherwise the unread sample Threshold alert
-- stops the procedure from creating a new one (Test 1 would return 0).
UPDATE BUDGET_ALERT SET Status='Read' WHERE Alert_ID IN (1,2);

-- Test 1 – first run: Food is at 80.63 percent, so one Threshold alert is created
CALL sp_generate_budget_alerts(1,@n);
SELECT @n AS Alerts_Created;
SELECT Alert_ID,Budget_ID,Category_ID,Alert_Type,Threshold_Value,Message,Status FROM BUDGET_ALERT WHERE
    Status='Unread';

-- Test 2 – after another Rs. 2000 food expense the run creates an Overspending alert (the Threshold alert is not repeated)
CALL sp_add_transaction(1,1,'2026-10-20',2000.00,'Expense','Restaurant','Family dinner',@id,@msg);
SELECT @msg AS Message;
CALL sp_generate_budget_alerts(1,@n);
SELECT @n AS Alerts_Created;
SELECT Alert_ID,Alert_Type,Threshold_Value,Message,Status FROM BUDGET_ALERT WHERE Status='Unread';

-- Test 3 – re-run with no new spending: nothing is duplicated
CALL sp_generate_budget_alerts(1,@n);
SELECT @n AS Alerts_Created_On_Rerun;

-- Test 4 – exception: budget 99 does not exist
CALL sp_generate_budget_alerts(99,@n);
SELECT @n AS Alerts_Created;

-- ===== sp_process_recurring_transactions =====
-- Before the run: recurring rules and their next run dates
SELECT Recurring_ID, Transaction_Type, Amount, Frequency, Next_Run_Date, Status FROM RECURRING_TRANSACTION;

-- Test 1 – run for 30 Nov 2026: two transactions are generated and both rules move to December
CALL sp_process_recurring_transactions('2026-11-30',@c,@f);
SELECT @c AS Created, @f AS Failed;
SELECT Recurring_ID, Next_Run_Date, Status FROM RECURRING_TRANSACTION;
SELECT Transaction_ID, Account_ID, Category_ID, Transaction_Date, Amount, Transaction_Type, Description FROM
    `TRANSACTION` WHERE Payee='Recurring';

-- Test 2 – run again for the same date: nothing is created twice
CALL sp_process_recurring_transactions('2026-11-30',@c,@f);
SELECT @c AS Created_On_Rerun, @f AS Failed;

-- Test 3 – failure isolation: with Salary Account set Inactive, both rules fail safely, nothing is inserted and the rules stay unchanged (the account is set back to Active afterwards)
UPDATE FINANCIAL_ACCOUNT SET Status='Inactive' WHERE Account_ID=1;
CALL sp_process_recurring_transactions('2026-12-31',@c,@f);
SELECT @c AS Created, @f AS Failed;
SELECT Recurring_ID, Next_Run_Date, Status FROM RECURRING_TRANSACTION;
UPDATE FINANCIAL_ACCOUNT SET Status='Active' WHERE Account_ID=1;

-- ===== JOINS =====
SELECT t.Transaction_ID, u.Full_Name, a.Account_Name, c.Category_Name, t.Amount
FROM `TRANSACTION` t
JOIN FINANCIAL_ACCOUNT a ON t.Account_ID = a.Account_ID
JOIN `USER` u ON a.User_ID = u.User_ID
LEFT JOIN CATEGORY c ON t.Category_ID = c.Category_ID
ORDER BY t.Transaction_ID;

SELECT b.Budget_Name, u.Full_Name, c.Category_Name, bi.Planned_Amount
FROM BUDGET_ITEM bi
JOIN BUDGET b ON bi.Budget_ID = b.Budget_ID
JOIN `USER` u ON b.User_ID = u.User_ID
JOIN CATEGORY c ON bi.Category_ID = c.Category_ID;

SELECT t.Transaction_ID, t.Amount, g.Tag_Name
FROM TRANSACTION_TAG_MAP m
JOIN `TRANSACTION` t ON m.Transaction_ID = t.Transaction_ID
JOIN TRANSACTION_TAG g ON m.Tag_ID = g.Tag_ID;

SELECT r.Recurring_ID, u.Full_Name, a.Account_Name, r.Amount, r.Next_Run_Date
FROM RECURRING_TRANSACTION r
JOIN `USER` u ON r.User_ID = u.User_ID
JOIN FINANCIAL_ACCOUNT a ON r.Account_ID = a.Account_ID;

SELECT x.Alert_ID, b.Budget_Name, c.Category_Name, x.Alert_Type, x.Status
FROM BUDGET_ALERT x
JOIN BUDGET b ON x.Budget_ID = b.Budget_ID
LEFT JOIN CATEGORY c ON x.Category_ID = c.Category_ID;

-- ===== SUBQUERIES =====
-- Expenses larger than the average expense
SELECT Transaction_ID, Amount FROM `TRANSACTION`
WHERE Transaction_Type = 'Expense' AND Status <> 'Deleted'
  AND Amount > (SELECT AVG(Amount) FROM `TRANSACTION`
                WHERE Transaction_Type = 'Expense' AND Status <> 'Deleted');

-- Categories that have no transactions
SELECT c.Category_Name FROM CATEGORY c
WHERE NOT EXISTS (SELECT 1 FROM `TRANSACTION` t WHERE t.Category_ID = c.Category_ID);

-- ===== VIEW =====
SELECT * FROM account_balance_view ORDER BY Account_ID;

-- ===== TRANSACTIONS: SAVEPOINT, ROLLBACK, COMMIT =====
START TRANSACTION;
UPDATE BUDGET SET Total_Limit = 16000 WHERE Budget_ID = 1;
SAVEPOINT before_change;
UPDATE BUDGET SET Total_Limit = 99999 WHERE Budget_ID = 1;
ROLLBACK TO SAVEPOINT before_change;
COMMIT;
SELECT Budget_ID, Total_Limit FROM BUDGET WHERE Budget_ID = 1;  -- 16000

START TRANSACTION;
UPDATE BUDGET SET Total_Limit = 1 WHERE Budget_ID = 1;
ROLLBACK;
SELECT Budget_ID, Total_Limit FROM BUDGET WHERE Budget_ID = 1;  -- still 16000

SHOW INDEX FROM `TRANSACTION`;
