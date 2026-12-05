-- Add your database schema definitions (CREATE TABLE statements) here
-- Add any necessary indexes, constraints, or relationships between tables
-- Add your roles, an example user for each role, and their permissions
--
-- You are NOT required to add the schema for the tables provided to you in the
-- starting database.

CREATE TABLE user (
    id      INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100)  NOT NULL,
    email         VARCHAR(255)  NOT NULL UNIQUE,
    password      VARCHAR(255)  NOT NULL,
    join_date     DATE          NOT NULL,
    bio           VARCHAR(500),
    profile_photo VARCHAR(255),
    wallet_balance  DECIMAL(10,2) NOT NULL DEFAULT 0,
    friends       INT           NOT NULL DEFAULT 0
);

CREATE TABLE friendship (
    id                INT AUTO_INCREMENT PRIMARY KEY,
    requested_id      INT NOT NULL,
    receiving_user_id INT NOT NULL,
    status            ENUM('Pending','Accepted','Denied') NOT NULL,
    created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (requested_id)      REFERENCES user(id),
    FOREIGN KEY (receiving_user_id) REFERENCES user(id)
);

CREATE TABLE user_library (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    game_id       BIGINT UNSIGNED NOT NULL,
    user_id       INT NOT NULL,
    price         DECIMAL(6,2) UNSIGNED,
    purchase_date DATE,
    session_start DATETIME,
    session_end   DATETIME,
    CONSTRAINT fk_user_library_game FOREIGN KEY (game_id) REFERENCES game(id),
    CONSTRAINT fk_user_library_user FOREIGN KEY (user_id) REFERENCES `user`(id)
);


CREATE TABLE review (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    game_id     BIGINT UNSIGNED NOT NULL,
    recommended BOOLEAN NOT NULL,
    text        TEXT,
    created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_review_user FOREIGN KEY (user_id) REFERENCES `user`(id),
    CONSTRAINT fk_review_game FOREIGN KEY (game_id) REFERENCES game(id)
);

CREATE TABLE review_comment (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    user_id    INT NOT NULL,
    review_id  INT NOT NULL,
    text       VARCHAR(1000),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_review_comment_user   FOREIGN KEY (user_id)   REFERENCES `user`(id),
    CONSTRAINT fk_review_comment_review FOREIGN KEY (review_id) REFERENCES review(id)
);

CREATE TABLE review_helpful_vote (
    id        INT AUTO_INCREMENT PRIMARY KEY,
    user_id   INT NOT NULL,
    review_id INT NOT NULL,
    helpful   BOOLEAN NOT NULL,
    UNIQUE (user_id, review_id),
    CONSTRAINT fk_helpful_vote_user   FOREIGN KEY (user_id)   REFERENCES `user`(id),
    CONSTRAINT fk_helpful_vote_review FOREIGN KEY (review_id) REFERENCES review(id)
);

CREATE TABLE wishlist (
    id                INT AUTO_INCREMENT PRIMARY KEY,
    user_id           INT NOT NULL,
    game_id           BIGINT UNSIGNED NOT NULL,
    price             DECIMAL(6,2) UNSIGNED,
    preference_number INT,
    CONSTRAINT fk_wishlist_user FOREIGN KEY (user_id) REFERENCES `user`(id),
    CONSTRAINT fk_wishlist_game FOREIGN KEY (game_id) REFERENCES game(id)
);

CREATE TABLE purchase (
    purchase_id   INT AUTO_INCREMENT PRIMARY KEY,
    user_id       INT NOT NULL,
    game_id       BIGINT UNSIGNED NOT NULL,
    price_paid    DECIMAL(10,2) NOT NULL,
    purchase_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES `user`(id),
    FOREIGN KEY (game_id) REFERENCES game(id)
);

ALTER TABLE `user` ADD CONSTRAINT wallet_nonnegative CHECK (wallet_balance >= 0); --cant go below 0--
ALTER TABLE user_library ADD COLUMN total_playtime_minutes INT UNSIGNED NOT NULL DEFAULT 0; --add like a minujte section--

ALTER TABLE user_library ADD CONSTRAINT uq_library_user_game  UNIQUE (user_id, game_id);--blocks duplicate info if a game is started on two diff device at same time--
ALTER TABLE wishlist     ADD CONSTRAINT uq_wishlist_user_game UNIQUE (user_id, game_id);

ALTER TABLE review ADD CONSTRAINT uq_review_user_game UNIQUE (user_id, game_id); -- one review per user per game

ALTER TABLE friendship
    ADD CONSTRAINT chk_no_self_friend CHECK (requested_id <> receiving_user_id);

ALTER TABLE friendship
    ADD COLUMN pair_low  INT GENERATED ALWAYS AS (LEAST(requested_id, receiving_user_id))    STORED, --this will make it so two friends are treated as one friendship instead of two seperate occasions, idk if that makes sense--
    ADD COLUMN pair_high INT GENERATED ALWAYS AS (GREATEST(requested_id, receiving_user_id)) STORED,
    ADD CONSTRAINT uq_friendship_pair UNIQUE (pair_low, pair_high);

--index for game titles--
ALTER TABLE game ADD FULLTEXT INDEX ft_game_title (title);

--index for game tag--
ALTER TABLE game_tag ADD INDEX idx_game_tag_tag_votes (tag_id, votes DESC);

--ROLES--
CREATE ROLE 'app_role', 'store_editor_role', 'support_role', 'dba_role';

--app--
GRANT EXECUTE ON steam.* TO 'app_role';
GRANT SELECT ON steam.game          TO 'app_role';
GRANT SELECT ON steam.company       TO 'app_role';
GRANT SELECT ON steam.game_company  TO 'app_role';
GRANT SELECT ON steam.genre         TO 'app_role';
GRANT SELECT ON steam.game_genre    TO 'app_role';
GRANT SELECT ON steam.tag           TO 'app_role';
GRANT SELECT ON steam.game_tag      TO 'app_role';
GRANT SELECT ON steam.`language`    TO 'app_role';
GRANT SELECT ON steam.game_language TO 'app_role';
GRANT SELECT ON steam.category      TO 'app_role';
GRANT SELECT ON steam.game_category TO 'app_role';

--store editor--
GRANT SELECT, INSERT, UPDATE ON steam.game      TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE ON steam.company   TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE ON steam.genre     TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE ON steam.tag       TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE ON steam.`language` TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE ON steam.category  TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON steam.game_company  TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON steam.game_genre    TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON steam.game_tag      TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON steam.game_language TO 'store_editor_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON steam.game_category TO 'store_editor_role';

--support--
GRANT SELECT (id, name, email, join_date, bio, profile_photo, wallet_balance, friends)
    ON steam.`user` TO 'support_role';
GRANT SELECT ON steam.user_library TO 'support_role';
GRANT SELECT ON steam.purchase     TO 'support_role';
GRANT SELECT ON steam.game         TO 'support_role';

--dba--
GRANT ALL PRIVILEGES ON steam.* TO 'dba_role' WITH GRANT OPTION;

---example users--

CREATE USER 'steam_app'@'localhost'      IDENTIFIED BY 'ChangeMe_App_1!';
CREATE USER 'editor_anna'@'localhost'    IDENTIFIED BY 'ChangeMe_Editor_1!';
CREATE USER 'support_sam'@'localhost'    IDENTIFIED BY 'ChangeMe_Support_1!';
CREATE USER 'dba_alex'@'localhost'       IDENTIFIED BY 'ChangeMe_Dba_1!';

--gran--
GRANT 'app_role'          TO 'steam_app'@'localhost';
GRANT 'store_editor_role' TO 'editor_anna'@'localhost';
GRANT 'support_role'      TO 'support_sam'@'localhost';
GRANT 'dba_role'          TO 'dba_alex'@'localhost';

--default roles--

SET DEFAULT ROLE ALL TO
    'steam_app'@'localhost', 'editor_anna'@'localhost',
    'support_sam'@'localhost', 'dba_alex'@'localhost';

--my extra thing. its a feature that lets users set a target price for a game they want and if its discounted to that price they get an alert--

ALTER TABLE wishlist ADD COLUMN target_price DECIMAL(6,2) UNSIGNED NULL;

CREATE TABLE price_history (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    game_id    BIGINT UNSIGNED NOT NULL,
    old_price  DECIMAL(6,2) UNSIGNED NOT NULL,
    new_price  DECIMAL(6,2) UNSIGNED NOT NULL,
    changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_price_history_game FOREIGN KEY (game_id) REFERENCES game(id),
    INDEX idx_price_history_game (game_id, changed_at)
);

CREATE TABLE price_alert (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    user_id    INT NOT NULL,
    game_id    BIGINT UNSIGNED NOT NULL,
    price      DECIMAL(6,2) UNSIGNED NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    seen       BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_price_alert_user FOREIGN KEY (user_id) REFERENCES `user`(id) ON DELETE CASCADE,
    CONSTRAINT fk_price_alert_game FOREIGN KEY (game_id) REFERENCES game(id),
    INDEX idx_price_alert_user_seen (user_id, seen, created_at)
);