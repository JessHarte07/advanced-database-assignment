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