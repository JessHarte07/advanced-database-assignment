-- Add sample data for the database tables that you create in this file
INSERT INTO User (name, email, password, join_date, bio, profile_photo, wallet_balance, friends)
VALUES
    ('Alex Johnson',   'alex.johnson@example.com',   'password', CURRENT_DATE, 'Big fan of RPGs and open-world games.',  NULL, 0, 3),
    ('Maria Garcia',   'maria.garcia@example.com',   'password', CURRENT_DATE, 'Indie game collector.',                  NULL, 0, 5),
    ('Liam O''Connor', 'liam.oconnor@example.com',   'password', CURRENT_DATE, 'Competitive FPS player.',                NULL, 0, 2),
    ('Priya Patel',    'priya.patel@example.com',    'password', CURRENT_DATE, 'Puzzle and strategy games all day.',     NULL, 0, 4),
    ('Noah Kim',       'noah.kim@example.com',       'password', CURRENT_DATE, 'Speedrunner in my spare time.',          NULL, 0, 1),
    ('Sofia Rossi',    'sofia.rossi@example.com',    'password', CURRENT_DATE, 'Cozy games and farming sims.',           NULL, 0, 6),
    ('Ethan Brown',    'ethan.brown@example.com',    'password', CURRENT_DATE, 'Just here for the Steam sales.',         NULL, 0, 0);

INSERT INTO friendship (requested_id, receiving_user_id, status, created_at) VALUES
(1, 2, 'Accepted', '2026-11-10 09:15:00'),
(1, 3, 'Accepted', '2026-11-11 14:30:00'),
(3, 2, 'Accepted', '2026-11-12 18:45:00'),
(4, 1, 'Accepted', '2026-11-14 11:00:00'),
(5, 2, 'Accepted', '2026-11-15 20:10:00'),
(6, 3, 'Accepted', '2026-11-18 16:25:00'),
(7, 1, 'Pending',  '2026-12-01 10:05:00'),
(6, 2, 'Pending',  '2026-12-02 13:40:00'),
(5, 4, 'Pending',  '2026-12-02 19:20:00'),
(4, 6, 'Denied',   '2026-11-20 08:50:00'),
(7, 3, 'Denied',   '2026-11-22 21:35:00');

 INSERT INTO review (user_id, game_id, recommended, text, created_at) VALUES
(1, 10, 1, 'A classic. The gunplay still feels great and every round is tense.',          '2026-11-12 19:20:00'),
(2, 10, 0, 'Too competitive for me. I got crushed in every match.',                        '2026-11-13 21:05:00'),
(3, 10, 1, 'Best team-based shooter ever made. Hours disappear playing this.',             '2026-11-14 22:40:00'),
(5, 10, 1, 'Simple, fast and still a great way to practise aim.',                          '2026-11-20 17:15:00'),
(1, 20, 1, 'The classes are fun and well balanced. Great with friends.',                   '2026-11-16 20:30:00'),
(4, 20, 1, 'Chaotic in the best way. Medic is my favourite class.',                        '2026-11-18 18:50:00'),
(6, 20, 0, 'Servers are empty most of the time and the graphics are dated.',               '2026-11-25 15:10:00'),
(2, 70, 1, 'A masterpiece. The pacing and atmosphere hold up after all these years.',      '2026-11-17 14:00:00'),
(3, 70, 1, 'Short but unforgettable. Every chapter has something memorable.',              '2026-11-21 23:25:00'),
(7, 70, 1, 'Got it in a sale and it was worth every cent.',                                '2026-12-01 12:45:00')

INSERT INTO review_comment (user_id, review_id, text, created_at) VALUES
(3, 1,  'Totally agree, the gunplay is still the best.',                 '2026-11-12 20:10:00'),
(1, 1,  'Thanks! Add me if you want to play a few rounds.',              '2026-11-12 21:00:00'),
(3, 2,  'Try the casual servers first, it gets easier with practice.',   '2026-11-13 22:15:00'),
(2, 2,  'Good tip, I might give it another go.',                         '2026-11-14 09:30:00'),
(5, 3,  'Same here, I lost a whole weekend to this game.',               '2026-11-15 10:45:00'),
(4, 5,  'The class balance is what keeps me coming back.',               '2026-11-16 21:20:00'),
(1, 6,  'Medic mains are the real heroes.',                              '2026-11-19 08:55:00'),
(4, 6,  'Haha, someone has to keep you all alive!',                      '2026-11-19 12:30:00'),
(1, 7,  'Fair point about the servers, but weekends are usually busy.',  '2026-11-26 16:00:00'),
(7, 8,  'Still one of the best openings in any game.',                   '2026-11-18 09:10:00'),
(2, 9,  'The chapter pacing is perfect, I replay it every year.',        '2026-11-22 13:40:00'),
(3, 10, 'Great pick for a sale, and it runs on anything.',               '2026-12-02 09:25:00');

INSERT INTO review_helpful_vote (user_id, review_id, helpful) VALUES
(2, 1, 1), (3, 1, 1), (5, 1, 1),
(1, 2, 0), (3, 2, 1), (5, 2, 0),
(1, 3, 1), (2, 3, 1), (5, 3, 1), (6, 3, 1),
(1, 4, 1), (3, 4, 1),
(4, 5, 1), (6, 5, 1),
(1, 6, 1), (2, 6, 1), (3, 6, 0),
(1, 7, 1), (4, 7, 0), (5, 7, 0),
(3, 8, 1), (7, 8, 1),
(2, 9, 1), (4, 9, 1), (7, 9, 1),
(1, 10, 0), (2, 10, 1);

INSERT INTO wishlist (user_id, game_id, preference_number) VALUES
(1, 30, 1), (1, 70, 2), (1, 80, 3),
(2, 20, 1), (2, 50, 2),
(3, 30, 1), (3, 60, 2), (3, 80, 3),
(4, 10, 1), (4, 40, 2),
(5, 20, 1), (5, 70, 2),
(6, 10, 1), (6, 30, 2), (6, 50, 3),
(7, 10, 1), (7, 60, 2);

UPDATE wishlist w
JOIN game g ON g.id = w.game_id
SET w.price = g.price
WHERE w.id > 0;

INSERT INTO purchase (user_id, game_id, price_paid, purchase_date) VALUES
(1, 10, 9.99, '2026-11-11 18:30:00'),
(2, 10, 9.99, '2026-11-12 20:15:00'),
(3, 10, 9.99, '2026-11-13 19:45:00'),
(5, 10, 9.99, '2026-11-19 16:20:00'),
(1, 20, 4.99, '2026-11-15 17:10:00'),
(4, 20, 4.99, '2026-11-17 21:00:00'),
(6, 20, 4.99, '2026-11-24 14:35:00'),
(2, 70, 9.99, '2026-11-16 13:25:00'),
(3, 70, 9.99, '2026-11-20 22:05:00'),
(7, 70, 9.99, '2026-11-30 11:50:00');

INSERT INTO price_history (game_id, old_price, new_price, changed_at) VALUES
(10, 14.99, 9.99, '2026-09-15 10:00:00'),
(30, 9.99, 4.99, '2026-10-01 10:00:00'),
(70, 12.99, 9.99, '2026-10-20 10:00:00'),
(20, 6.99, 4.99, '2026-11-01 10:00:00');

UPDATE wishlist SET target_price = 2.99 WHERE user_id = 1 AND game_id = 30;
UPDATE wishlist SET target_price = 2.99 WHERE user_id = 3 AND game_id = 30;
UPDATE wishlist SET target_price = 3.99 WHERE user_id = 2 AND game_id = 20;
UPDATE wishlist SET target_price = 4.00 WHERE user_id = 5 AND game_id = 20;
UPDATE wishlist SET target_price = 5.99 WHERE user_id = 4 AND game_id = 10;
UPDATE wishlist SET target_price = 7.99 WHERE user_id = 6 AND game_id = 10;
UPDATE wishlist SET target_price = 4.99 WHERE user_id = 7 AND game_id = 10;