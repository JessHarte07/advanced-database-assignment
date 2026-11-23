-- Add your database schema definitions (CREATE TABLE statements) here
-- Add any necessary indexes, constraints, or relationships between tables
-- Add your roles, an example user for each role, and their permissions
--
-- You are NOT required to add the schema for the tables provided to you in the
-- starting database.

CREATE TABLE User (
    UniqueID      INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100)  NOT NULL,
    email         VARCHAR(255)  NOT NULL UNIQUE,
    password      VARCHAR(255)  NOT NULL,
    join_date     DATE          NOT NULL,
    bio           VARCHAR(500),
    profile_photo VARCHAR(255),
    steam_wallet  DECIMAL(10,2) NOT NULL DEFAULT 0,
    friends       INT           NOT NULL DEFAULT 0
);

INSERT INTO User (name, email, password, join_date, bio, profile_photo, steam_wallet, friends)
VALUES
    ('Alex Johnson',   'alex.johnson@example.com',   'password', CURRENT_DATE, 'Big fan of RPGs and open-world games.',  NULL, 0, 3),
    ('Maria Garcia',   'maria.garcia@example.com',   'password', CURRENT_DATE, 'Indie game collector.',                  NULL, 0, 5),
    ('Liam O''Connor', 'liam.oconnor@example.com',   'password', CURRENT_DATE, 'Competitive FPS player.',                NULL, 0, 2),
    ('Priya Patel',    'priya.patel@example.com',    'password', CURRENT_DATE, 'Puzzle and strategy games all day.',     NULL, 0, 4),
    ('Noah Kim',       'noah.kim@example.com',       'password', CURRENT_DATE, 'Speedrunner in my spare time.',          NULL, 0, 1),
    ('Sofia Rossi',    'sofia.rossi@example.com',    'password', CURRENT_DATE, 'Cozy games and farming sims.',           NULL, 0, 6),
    ('Ethan Brown',    'ethan.brown@example.com',    'password', CURRENT_DATE, 'Just here for the Steam sales.',         NULL, 0, 0);