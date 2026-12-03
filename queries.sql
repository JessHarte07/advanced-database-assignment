-- Add any queries that you write against the database in this file
-- Add any stored procedures, triggers, or views as needed here
CREATE PROCEDURE buy_game(IN p_user_id INT, IN p_game_id BIGINT UNSIGNED)
BEGIN
    DECLARE v_price DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;             --this whole section is for if theres any sort of error. itll revert everything to the start--
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT price INTO v_price FROM game WHERE id = p_game_id;

    -- charges only if the game exists, funds are enough, and it isn't already owned
    UPDATE `user`
    SET wallet_balance = wallet_balance - v_price
    WHERE id = p_user_id
      AND wallet_balance >= v_price
      AND NOT EXISTS (SELECT 1 FROM user_library
                      WHERE user_id = p_user_id AND game_id = p_game_id);

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Purchase failed: insufficient funds, game already owned, or game not found';
    END IF;

    INSERT INTO user_library (user_id, game_id) VALUES (p_user_id, p_game_id); --adds game to library--
    INSERT INTO purchase (user_id, game_id, price_paid) VALUES (p_user_id, p_game_id, v_price); --adds game to purchase hsitory--
    DELETE FROM wishlist WHERE user_id = p_user_id AND game_id = p_game_id; --removes game from wishlist--

    COMMIT;
END;

--test i ran--

UPDATE `user` SET wallet_balance = 50 WHERE id = 1;   
CALL buy_game(1, 10);              

SELECT p.purchase_date, g.title AS game, p.price_paid
FROM purchase p
JOIN game g ON g.id = p.game_id
WHERE p.user_id = 1
ORDER BY p.purchase_date DESC;
--end test--