-- Lab 10
CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    balance DECIMAL(10, 2) DEFAULT 0.00
);

CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    shop VARCHAR(100) NOT NULL,
    product VARCHAR(100) NOT NULL,
    price DECIMAL(10, 2) NOT NULL
);

INSERT INTO accounts (name, balance) VALUES
    ('Alice', 1000.00),
    ('Bob', 500.00),
    ('Wally', 750.00);

INSERT INTO products (shop, product, price) VALUES
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

SELECT * FROM accounts;
SELECT * FROM products;

-- 2. Task 1: Basic Transaction with COMMIT
-- Objective: Transfer money between accounts using a transaction.
BEGIN;

UPDATE accounts
SET balance = balance - 100.00
WHERE name = 'Alice';

UPDATE accounts
SET balance = balance + 100.00
WHERE name = 'Bob';

COMMIT;

SELECT name, balance
FROM accounts;

-- Questions and Answers
-- a) What are the balances of Alice and Bob after the transaction?
-- Alice has $900, and Bob has $600.

-- b) Why is it important to group these two UPDATE statements in a single transaction?
-- Because both operations must succeed together. It prevents incomplete money transfers and maintains data consistency.

-- c) What would happen if the system crashed between the two UPDATE statements without a transaction?
-- Alice's money could be deducted without being credited to Bob. This would cause data inconsistency.

-- 3. Task 2: Using ROLLBACK
BEGIN;

UPDATE accounts
SET balance = balance - 500.00
WHERE name = 'Alice';

SELECT * FROM accounts
WHERE name = 'Alice';

ROLLBACK;

SELECT * FROM accounts
WHERE name = 'Alice';

-- a) What was Alice's balance after the UPDATE but before ROLLBACK?
-- $400.00.

-- b) What is Alice's balance after ROLLBACK?
-- $900.00.

-- c) In what situations would you use ROLLBACK in a real application?
-- When an error occurs, incorrect data is entered, or a transaction must be cancelled. It restores the previous database state.

-- 4. Task 3: Working with SAVEPOINTs
BEGIN;

UPDATE accounts
SET balance = balance - 100.00
WHERE name = 'Alice';

SAVEPOINT my_savepoint;

UPDATE accounts
SET balance = balance + 100.00
WHERE name = 'Bob';

ROLLBACK TO my_savepoint;

UPDATE accounts
SET balance = balance + 100.00
WHERE name = 'Wally';

COMMIT;

SELECT name, balance
FROM accounts;

-- a) After COMMIT, what are the balances of Alice, Bob, and Wally?
-- Alice: $800
-- Bob: $600
-- Wally: $850

-- b) Was Bob's account ever credited? Why or why not in the final state?
-- Yes. Bob was temporarily credited $100, but ROLLBACK TO reversed that change. Therefore, his final balance remained $600.

-- c) What is the advantage of using SAVEPOINT over starting a new transaction?
-- SAVEPOINT allows partial rollback without cancelling the entire transaction. It provides better control over multiple operations.

-- 5. Task 4: Isolation Level Demonstration
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;

SELECT * FROM products
WHERE shop = 'Joe''s Shop';

-- Wait for Terminal 2 to COMMIT

SELECT * FROM products
WHERE shop = 'Joe''s Shop';

COMMIT;

BEGIN;

DELETE FROM products
WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Fanta', 3.50);

COMMIT;

DELETE FROM products;

INSERT INTO products (shop, product, price) VALUES
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;

SELECT * FROM products
WHERE shop = 'Joe''s Shop';

-- Wait for Terminal 2 to COMMIT

SELECT * FROM products
WHERE shop = 'Joe''s Shop';

COMMIT;

BEGIN;

DELETE FROM products
WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Fanta', 3.50);

COMMIT;

-- a) In Scenario A, what data does Terminal 1 see before and after Terminal 2 commits?
-- Before: Coke and Pepsi. After: Fanta.

-- b) In Scenario B, what data does Terminal 1 see?
-- Terminal 1 sees Coke and Pepsi in both queries because SERIALIZABLE uses a consistent transaction snapshot.

-- c) Explain the difference in behavior between READ COMMITTED and SERIALIZABLE.
-- READ COMMITTED sees newly committed changes in each query. SERIALIZABLE provides stronger isolation and makes concurrent transactions behave as if executed sequentially.

-- 6. Task 5: Phantom Read Demonstration
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;

SELECT MAX(price), MIN(price)
FROM products
WHERE shop = 'Joe''s Shop';

-- Wait for Terminal 2

SELECT MAX(price), MIN(price)
FROM products
WHERE shop = 'Joe''s Shop';

COMMIT;

BEGIN;

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Sprite', 4.00);

COMMIT;

-- a) Does Terminal 1 see the new product inserted by Terminal 2?
-- No. Terminal 1 does not see the new Sprite product because it uses the same snapshot.

-- b) What is a phantom read?
-- A phantom read occurs when a repeated query returns additional or missing rows due to another transaction's changes.

-- c) Which isolation level prevents phantom reads?
-- SERIALIZABLE prevents phantom reads. PostgreSQL REPEATABLE READ also prevents them.

-- 7. Task 6: Dirty Read Demonstration
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

SELECT * FROM products
WHERE shop = 'Joe''s Shop';

-- Wait for Terminal 2 UPDATE

SELECT * FROM products
WHERE shop = 'Joe''s Shop';

-- Wait for Terminal 2 ROLLBACK

SELECT * FROM products
WHERE shop = 'Joe''s Shop';

COMMIT;

BEGIN;

UPDATE products
SET price = 99.99
WHERE product = 'Fanta';

ROLLBACK;

-- a) Did Terminal 1 see the price of 99.99? Why is this problematic?
-- No. PostgreSQL does not allow dirty reads. Seeing uncommitted data could lead to incorrect decisions.

-- b) What is a dirty read?
-- A dirty read occurs when a transaction reads uncommitted changes made by another transaction.

-- c) Why should READ UNCOMMITTED be avoided in most applications?
-- It can expose inconsistent or temporary data. This may cause incorrect calculations and decisions.

-- 8. Independent Exercises
BEGIN;

DO $$
DECLARE
    v_balance DECIMAL(10,2);
BEGIN
    SELECT balance INTO v_balance
    FROM accounts
    WHERE name = 'Bob'
    FOR UPDATE;

    IF v_balance IS NULL THEN
        RAISE EXCEPTION 'Bob not found';
    END IF;

    IF v_balance < 200 THEN
        RAISE EXCEPTION 'Insufficient funds';
    END IF;

    UPDATE accounts
    SET balance = balance - 200
    WHERE name = 'Bob';

    UPDATE accounts
    SET balance = balance + 200
    WHERE name = 'Wally';
END $$;

COMMIT;

-- Exercise 2
BEGIN;

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Pepsi Max', 4.00);

SAVEPOINT sp1;

UPDATE products
SET price = 5.00
WHERE product = 'Pepsi Max';

SAVEPOINT sp2;

DELETE FROM products
WHERE product = 'Pepsi Max';

ROLLBACK TO sp1;

COMMIT;

SELECT * FROM products
WHERE product = 'Pepsi Max';


-- Exercise 3
INSERT INTO accounts (name, balance)
VALUES ('ConcurrentUser', 500.00);

BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;

SELECT balance
FROM accounts
WHERE name = 'ConcurrentUser';

UPDATE accounts
SET balance = balance - 400
WHERE name = 'ConcurrentUser'
AND balance >= 400;

COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;

SELECT balance
FROM accounts
WHERE name = 'ConcurrentUser';

UPDATE accounts
SET balance = balance - 400
WHERE name = 'ConcurrentUser'
AND balance >= 400;

COMMIT;

UPDATE accounts
SET balance = 500.00
WHERE name = 'ConcurrentUser';

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;

SELECT balance
FROM accounts
WHERE name = 'ConcurrentUser';

UPDATE accounts
SET balance = balance - 400
WHERE name = 'ConcurrentUser'
AND balance >= 400;

COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;

SELECT balance
FROM accounts
WHERE name = 'ConcurrentUser';

UPDATE accounts
SET balance = balance - 400
WHERE name = 'ConcurrentUser'
AND balance >= 400;

COMMIT;

-- Exercise 4
CREATE TABLE Sells (
    shop VARCHAR(100),
    product VARCHAR(100),
    price DECIMAL(10,2)
);

INSERT INTO Sells VALUES
    ('Shop A', 'Product A', 10.00),
    ('Shop A', 'Product B', 20.00);

SELECT MAX(price)
FROM Sells;

UPDATE Sells
SET price = price + 100;

SELECT MIN(price)
FROM Sells;

