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

CREATE PROCEDURE start_playing(IN p_user_id INT, IN p_game_id BIGINT UNSIGNED) --my start playing procd=edure--
BEGIN
    DECLARE v_owned INT;
    DECLARE v_active INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION; --this is a transaction because i want to make sure everything is done or nothing is done if theres an error--

    SELECT COUNT(*) INTO v_owned --this is to check if the user owns the game or not--
    FROM user_library
    WHERE user_id = p_user_id AND game_id = p_game_id
    FOR UPDATE;

    SELECT COUNT(*) INTO v_active --this is to check if the user is already playing a game or not--
    FROM user_library 
    WHERE user_id = p_user_id AND session_start IS NOT NULL AND session_end IS NULL
    FOR UPDATE;

    IF v_owned = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User does not own this game'; 
    END IF;
    IF v_active > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User is already playing a game';
    END IF;

    UPDATE user_library
    SET session_start = NOW(), session_end = NULL
    WHERE user_id = p_user_id AND game_id = p_game_id;

    COMMIT;
END;

--stop playing #procedure--
CREATE PROCEDURE stop_playing(IN p_user_id INT, IN p_game_id BIGINT UNSIGNED)
BEGIN
    UPDATE user_library
    SET total_playtime_minutes = total_playtime_minutes + TIMESTAMPDIFF(MINUTE, session_start, NOW()), --this is to add the time played to the total playtime--
        session_end = NOW()
    WHERE user_id = p_user_id AND game_id = p_game_id
      AND session_start IS NOT NULL AND session_end IS NULL; --this is to make sure the user is actually playing the game--

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No active session for this game'; 
    END IF;
END;

--show the stats on owned games--

CREATE PROCEDURE get_owned_games(IN p_user_id INT) 
BEGIN
    SELECT g.id AS game_id, --this is to show the stats on the owned games--
           g.title,
           l.total_playtime_minutes AS minutes_played,
           l.session_start AS last_played
    FROM user_library l
    JOIN game g ON g.id = l.game_id
    WHERE l.user_id = p_user_id
    ORDER BY l.session_start IS NULL, l.session_start DESC;
END;

--add game to wishliost--

CREATE PROCEDURE add_to_wishlist(IN p_user_id INT, IN p_game_id BIGINT UNSIGNED)
BEGIN
    INSERT INTO wishlist (user_id, game_id, price, preference_number)
    SELECT p_user_id, g.id, g.price,
           (SELECT COALESCE(MAX(preference_number), 0) + 1 FROM wishlist WHERE user_id = p_user_id)--this is to add the game to the wishlist and set the preference number to the next available number--
    FROM game g
    WHERE g.id = p_game_id
      AND NOT EXISTS (SELECT 1 FROM user_library WHERE user_id = p_user_id AND game_id = p_game_id) --this is to make sure the user doesnt already own the game--
      AND NOT EXISTS (SELECT 1 FROM wishlist     WHERE user_id = p_user_id AND game_id = p_game_id);--this is to make sure the user doesnt already have the game on their wishlist--

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot add: game not found, already owned, or already on wishlist';
    END IF;
END;

-- wishloist as a list--

CREATE PROCEDURE get_wishlist(IN p_user_id INT) 
BEGIN
    SELECT w.preference_number, --this is to show the wishlist as a list with the preference number, game id, title, price, release date, description, header image, and metacritic score--
           g.id AS game_id,
           g.title,
           g.price,
           g.release_date,
           g.description,
           g.header_image,
           g.metacritic_score
    FROM wishlist w
    JOIN game g ON g.id = w.game_id --this is to join the wishlist and game tables to get the game information--
    WHERE w.user_id = p_user_id --this is to make sure the wishlist is for the correct user--
    ORDER BY w.preference_number; --orders--
END;

--test fior this--
UPDATE `user` SET wallet_balance = 50 WHERE id = 1;   

CALL add_to_wishlist(1, 20);
CALL add_to_wishlist(1, 30);
CALL get_wishlist(1);                 

CALL buy_game(1, 20);                 
CALL get_wishlist(1);                

CALL start_playing(1, 20);
UPDATE user_library SET session_start = NOW() - INTERVAL 5 MINUTE WHERE user_id = 1 AND game_id = 20;
CALL stop_playing(1, 20);
CALL get_owned_games(1);              

CALL start_playing(1, 30);     


--review game procedure-- 

CREATE PROCEDURE review_game(
    IN p_user_id INT, IN p_game_id BIGINT UNSIGNED, --this is to review a game and make sure the user owns the game and has not already reviewed it--
    IN p_recommended TINYINT(1), IN p_text TEXT) --this is to set the recommended value and the text of the review--
BEGIN
    DECLARE v_owned INT;

    DECLARE EXIT HANDLER FOR 1062
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'You have already reviewed this game';

    SELECT COUNT(*) INTO v_owned
    FROM user_library WHERE user_id = p_user_id AND game_id = p_game_id; --this is to check if the user owns the game--

    IF v_owned = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'You must own a game to review it';
    END IF;

    INSERT INTO review (user_id, game_id, recommended, text)
    VALUES (p_user_id, p_game_id, p_recommended, p_text);
END;

--vote on others revews--

CREATE PROCEDURE vote_review(
    IN p_user_id INT, IN p_review_id INT, IN p_helpful TINYINT(1))
BEGIN
    DECLARE v_author INT; 

    SELECT user_id INTO v_author FROM review WHERE id = p_review_id; --this is to get the author of the review--

    IF v_author IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Review not found';
    END IF;
    IF v_author = p_user_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'You cannot vote on your own review';
    END IF;

    INSERT INTO review_helpful_vote (user_id, review_id, helpful) --this is to insert the vote into the review_helpful_vote table--
    VALUES (p_user_id, p_review_id, p_helpful)
    ON DUPLICATE KEY UPDATE helpful = VALUES(helpful);
END;

--list of game reviews--


CREATE PROCEDURE get_game_reviews(IN p_game_id BIGINT UNSIGNED)
BEGIN
    SELECT r.id AS review_id, --makes a list of game reviews with the review id, reviewer name, recommended value, text, created at, helpful votes, and unhelpful votes--
           u.name AS reviewer,
           r.recommended,
           r.text,
           r.created_at,
           COALESCE(v.helpful_votes, 0)   AS helpful_votes,
           COALESCE(v.unhelpful_votes, 0) AS unhelpful_votes
    FROM review r
    JOIN `user` u ON u.id = r.user_id
    LEFT JOIN ( --this is to get the helpful and unhelpful votes for each review--
        SELECT review_id,
               SUM(helpful = 1) AS helpful_votes,
               SUM(helpful = 0) AS unhelpful_votes
        FROM review_helpful_vote
        GROUP BY review_id
    ) v ON v.review_id = r.id
    WHERE r.game_id = p_game_id
    ORDER BY helpful_votes DESC, r.created_at DESC;
END;

--apply a tag to the game--


CREATE PROCEDURE apply_tag(
    IN p_user_id INT, IN p_game_id BIGINT UNSIGNED, IN p_tag_name VARCHAR(100))
BEGIN
    DECLARE v_tag_id BIGINT UNSIGNED;
    DECLARE v_owned INT;

    SELECT id INTO v_tag_id FROM tag WHERE name = p_tag_name; --this is to get the tag id from the tag name--
    SELECT COUNT(*) INTO v_owned  --this is to check if the user owns the game--
    FROM user_library WHERE user_id = p_user_id AND game_id = p_game_id; --THIS IS TO CHECK IF THE USER OWNS THE GAME--

    IF v_tag_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tag not found';
    END IF;
    IF v_owned = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'You must own a game to tag it';
    END IF;

    INSERT INTO game_tag (game_id, tag_id, votes)
    VALUES (p_game_id, v_tag_id, 1)
    ON DUPLICATE KEY UPDATE votes = votes + 1;
END;


--friend requests--

CREATE PROCEDURE send_friend_request(IN p_user_id INT, IN p_target_id INT)
BEGIN
    DECLARE v_exists INT;

    DECLARE EXIT HANDLER FOR 1062 --this is to check if the friend request already exists or if they are already friends {ero 1062 is the error for duplicate entries}--
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A request already exists between these users, or they are already friends';

    IF p_user_id = p_target_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'You cannot send a friend request to yourself';
    END IF;

    SELECT COUNT(*) INTO v_exists FROM `user` WHERE id = p_target_id;
    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found';
    END IF;

    UPDATE friendship --this is to update the friendship table to set the status to pending if the request was previously denied--
    SET requested_id = p_user_id,
        receiving_user_id = p_target_id,
        status = 'Pending',
        created_at = NOW()
    WHERE status = 'Denied'
      AND ((requested_id = p_user_id AND receiving_user_id = p_target_id)
        OR (requested_id = p_target_id AND receiving_user_id = p_user_id));

    IF ROW_COUNT() = 0 THEN
        INSERT INTO friendship (requested_id, receiving_user_id, status)
        VALUES (p_user_id, p_target_id, 'Pending');
    END IF;
END;

--accept or decline request--

CREATE PROCEDURE respond_friend_request(IN p_user_id INT, IN p_requester_id INT, IN p_accept BOOLEAN)
BEGIN
    UPDATE friendship
    SET status = IF(p_accept, 'Accepted', 'Denied')
    WHERE receiving_user_id = p_user_id
      AND requested_id = p_requester_id
      AND status = 'Pending';

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No pending request from this user';
    END IF;
END;


--#trigger to keep the friends in sync--

CREATE TRIGGER trg_friendship_count
AFTER UPDATE ON friendship
FOR EACH ROW
BEGIN
    IF OLD.status <> 'Accepted' AND NEW.status = 'Accepted' THEN
        UPDATE `user` SET friends = friends + 1
        WHERE id IN (NEW.requested_id, NEW.receiving_user_id);
    ELSEIF OLD.status = 'Accepted' AND NEW.status <> 'Accepted' THEN
        UPDATE `user` SET friends = friends - 1
        WHERE id IN (NEW.requested_id, NEW.receiving_user_id);
    END IF;
END;


--each friendship store once--
CREATE OR REPLACE VIEW v_friends AS
SELECT requested_id AS user_id, receiving_user_id AS friend_id, created_at AS requested_on
FROM friendship WHERE status = 'Accepted'
UNION ALL
SELECT receiving_user_id, requested_id, created_at
FROM friendship WHERE status = 'Accepted';

--shows the public info--
DROP PROCEDURE IF EXISTS get_friends;
CREATE PROCEDURE get_friends(IN p_user_id INT)
BEGIN
    SELECT u.id AS friend_id, u.name, u.profile_photo, v.requested_on
    FROM v_friends v
    JOIN `user` u ON u.id = v.friend_id
    WHERE v.user_id = p_user_id
    ORDER BY u.name;
END;

--search feature--


DROP PROCEDURE IF EXISTS search_games;
CREATE PROCEDURE search_games(IN p_term VARCHAR(255))
BEGIN
    DECLARE v_term VARCHAR(255);

    SET p_term = TRIM(p_term);
    IF p_term IS NULL OR p_term = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Search term cannot be empty';
    END IF;

    SET v_term = REPLACE(REPLACE(REPLACE(p_term, '\\', '\\\\'), '%', '\\%'), '_', '\\_');

    SELECT id AS game_id, title, price, release_date, header_image, metacritic_score
    FROM game
    WHERE title LIKE CONCAT('%', v_term, '%')
    ORDER BY CASE
                 WHEN title = p_term THEN 0
                 WHEN title LIKE CONCAT(v_term, '%') THEN 1
                 ELSE 2
             END,
             title
    LIMIT 50;
END;

--browse top 20 for a tag--


CREATE PROCEDURE browse_tag(IN p_tag_id BIGINT UNSIGNED)
BEGIN
    SELECT g.id AS game_id, g.title, g.price, g.release_date, g.header_image,
           g.metacritic_score, gt.votes
    FROM game_tag gt
    JOIN game g ON g.id = gt.game_id
    WHERE gt.tag_id = p_tag_id
    ORDER BY gt.votes DESC, g.title
    LIMIT 20;
END;

--game stats--


CREATE PROCEDURE get_game_stats(IN p_game_id BIGINT UNSIGNED)
BEGIN
    DECLARE v_exists INT;

    SELECT COUNT(*) INTO v_exists FROM game WHERE id = p_game_id;
    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Game not found';
    END IF;

    SELECT g.id AS game_id,
           g.title,
           (SELECT COUNT(*)
            FROM user_library l
            WHERE l.game_id = g.id) AS owners,
           (SELECT ROUND(COALESCE(SUM(l.total_playtime_minutes), 0) / 60, 2)
            FROM user_library l
            WHERE l.game_id = g.id) AS total_hours_played,
           (SELECT COUNT(*)
            FROM review r
            WHERE r.game_id = g.id) AS review_count,
           (SELECT ROUND(100 * AVG(r.recommended), 1)
            FROM review r
            WHERE r.game_id = g.id) AS percent_recommended
    FROM game g
    WHERE g.id = p_game_id;
END;

--target price--


DROP TRIGGER IF EXISTS trg_game_price_change;
CREATE TRIGGER trg_game_price_change
AFTER UPDATE ON game
FOR EACH ROW
BEGIN
    IF NEW.price <> OLD.price THEN
        INSERT INTO price_history (game_id, old_price, new_price)
        VALUES (NEW.id, OLD.price, NEW.price);

        UPDATE wishlist SET price = NEW.price WHERE game_id = NEW.id;

        IF NEW.price < OLD.price THEN
            INSERT INTO price_alert (user_id, game_id, price)
            SELECT user_id, NEW.id, NEW.price
            FROM wishlist
            WHERE game_id = NEW.id
              AND target_price IS NOT NULL
              AND NEW.price <= target_price;
        END IF;
    END IF;
END;

DROP PROCEDURE IF EXISTS set_target_price;
CREATE PROCEDURE set_target_price(
    IN p_user_id INT, IN p_game_id BIGINT UNSIGNED, IN p_target DECIMAL(6,2))
BEGIN
    DECLARE v_on_wishlist INT;

    SELECT COUNT(*) INTO v_on_wishlist
    FROM wishlist WHERE user_id = p_user_id AND game_id = p_game_id;

    IF v_on_wishlist = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Game is not on your wishlist';
    END IF;
    IF p_target < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Target price cannot be negative';
    END IF;

    UPDATE wishlist SET target_price = p_target
    WHERE user_id = p_user_id AND game_id = p_game_id;
END;

DROP PROCEDURE IF EXISTS get_price_alerts;
CREATE PROCEDURE get_price_alerts(IN p_user_id INT)
BEGIN
    SELECT a.id AS alert_id, g.id AS game_id, g.title, a.price AS new_price, a.created_at
    FROM price_alert a
    JOIN game g ON g.id = a.game_id
    WHERE a.user_id = p_user_id AND a.seen = FALSE
    ORDER BY a.created_at DESC;
END;

DROP PROCEDURE IF EXISTS dismiss_alert;
CREATE PROCEDURE dismiss_alert(IN p_user_id INT, IN p_alert_id INT)
BEGIN
    UPDATE price_alert SET seen = TRUE
    WHERE id = p_alert_id AND user_id = p_user_id AND seen = FALSE;

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Alert not found or already dismissed';
    END IF;
END;


DROP PROCEDURE IF EXISTS get_price_history;
CREATE PROCEDURE get_price_history(IN p_game_id BIGINT UNSIGNED)
BEGIN
    SELECT changed_at, old_price, new_price,
           ROUND(100 * (new_price - old_price) / NULLIF(old_price, 0), 1) AS percent_change
    FROM price_history
    WHERE game_id = p_game_id
    ORDER BY changed_at DESC;
END;

--decimal broke for get price history so i changed--
DROP PROCEDURE IF EXISTS get_price_history;
CREATE PROCEDURE get_price_history(IN p_game_id BIGINT UNSIGNED)
BEGIN
    SELECT changed_at, old_price, new_price,
           ROUND(100 * (CAST(new_price AS DECIMAL(7,2)) - CAST(old_price AS DECIMAL(7,2)))
                 / NULLIF(old_price, 0), 1) AS percent_change
    FROM price_history
    WHERE game_id = p_game_id
    ORDER BY changed_at DESC;
END;

--user creation i forgot about--
DROP PROCEDURE IF EXISTS create_account;
CREATE PROCEDURE create_account(
    IN p_name VARCHAR(100), IN p_email VARCHAR(255), IN p_password_hash VARCHAR(255),
    IN p_bio VARCHAR(500), IN p_profile_photo VARCHAR(255))
BEGIN
    DECLARE EXIT HANDLER FOR 1062
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'An account with this email already exists';

    IF TRIM(COALESCE(p_name, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Name cannot be empty';
    END IF;
    IF p_email IS NULL OR p_email NOT LIKE '_%@_%._%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid email address';
    END IF;
    IF TRIM(COALESCE(p_password_hash, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Password cannot be empty';
    END IF;

    INSERT INTO `user` (name, email, password, join_date, bio, profile_photo)
    VALUES (TRIM(p_name), LOWER(TRIM(p_email)), p_password_hash, CURDATE(), p_bio, p_profile_photo);

    SELECT LAST_INSERT_ID() AS new_user_id;
END;

--add funds--


DROP PROCEDURE IF EXISTS add_funds;
CREATE PROCEDURE add_funds(IN p_user_id INT, IN p_amount DECIMAL(10,2))
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must be greater than zero';
    END IF;
    IF p_amount > 500 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Maximum top-up is 500.00';
    END IF;

    UPDATE `user` SET wallet_balance = wallet_balance + p_amount WHERE id = p_user_id;

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found';
    END IF;

    SELECT wallet_balance FROM `user` WHERE id = p_user_id;
END;

--get profile--

DROP PROCEDURE IF EXISTS get_user_profile;
CREATE PROCEDURE get_user_profile(IN p_user_id INT)
BEGIN
    DECLARE v_exists INT;

    SELECT COUNT(*) INTO v_exists FROM `user` WHERE id = p_user_id; --check if user exists--
    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found'; --if they dont this is the thing to say that--
    END IF;

    SELECT u.id AS user_id,
           u.name,
           u.bio,
           u.profile_photo,
           u.join_date,
           (SELECT COUNT(*) FROM user_library l WHERE l.user_id = u.id) AS games_owned, --this is the number of games owned by the user--
           (SELECT COUNT(*) FROM friendship f --this is the number of friends the user has--
            WHERE f.status = 'Accepted'
              AND (f.requested_id = u.id OR f.receiving_user_id = u.id)) AS friend_count --also counts the number of friends the user has--
    FROM `user` u
    WHERE u.id = p_user_id;
END;


--delete user--


DROP PROCEDURE IF EXISTS delete_user;
CREATE PROCEDURE delete_user(IN p_user_id INT)
BEGIN
    DECLARE v_id INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;   --its a transaction cause i want to make sure everything is deleted or nothing is deleted if theres an error--

    SELECT id INTO v_id FROM `user` WHERE id = p_user_id FOR UPDATE;
    IF v_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found';
    END IF;

    UPDATE `user`
    SET friends = friends - 1
    WHERE id IN (SELECT receiving_user_id FROM friendship
                 WHERE requested_id = p_user_id AND status = 'Accepted'
                 UNION
                 SELECT requested_id FROM friendship
                 WHERE receiving_user_id = p_user_id AND status = 'Accepted');

    DELETE FROM review_helpful_vote
    WHERE user_id = p_user_id
       OR review_id IN (SELECT id FROM review WHERE user_id = p_user_id);

    DELETE FROM review_comment
    WHERE user_id = p_user_id
       OR review_id IN (SELECT id FROM review WHERE user_id = p_user_id);

    DELETE FROM review       WHERE user_id = p_user_id;
    DELETE FROM friendship   WHERE requested_id = p_user_id OR receiving_user_id = p_user_id;
    DELETE FROM wishlist     WHERE user_id = p_user_id;
    DELETE FROM price_alert  WHERE user_id = p_user_id;
    DELETE FROM user_library WHERE user_id = p_user_id;
    DELETE FROM purchase     WHERE user_id = p_user_id;
    DELETE FROM `user`       WHERE id = p_user_id;

    COMMIT;
END;

--test for those things {delete user, get profile, add funds, create account}--
CALL create_account('Test User', 'test@example.com', 'hash123', 'Delete me', NULL);   
CALL create_account('Dup', 'TEST@example.com', 'x', NULL, NULL);                      
CALL add_funds(8, 20.00);                                                            
CALL add_funds(8, -5);                                                                
CALL buy_game(8, 20);                                                                 
CALL review_game(8, 20, 1, 'Test review');
CALL vote_review(1, LAST_INSERT_ID(), 1);                                             
CALL send_friend_request(8, 1);
CALL respond_friend_request(1, 8, 1);
CALL get_user_profile(8);                                                             

SELECT friends FROM `user` WHERE id = 1;                                              
CALL delete_user(8);
SELECT friends FROM `user` WHERE id = 1;                                              
SELECT COUNT(*) FROM user_library WHERE user_id = 8;                                  
CALL get_user_profile(8);           