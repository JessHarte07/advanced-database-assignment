-- Add any queries that you write against the database in this file
-- Add any stored procedures, triggers, or views as needed here
start TRANSACTION;

select u.wallet_balance, g.price,

into @balance, @price
from user u
join game g on g.id = :game_id
where u.id = :user_id
    and not exists (
        select 1 from user_library ul
        where ul.user_id =:user_id
)

FOR UPDATE;

UPDATE user
SET wallet_balance = wallet_balance - @price
WHERE id = :user_id
  AND  wallet_balance >= @price;

INSERT INTO purchases (user_id, game_id, price_paid)
VALUES (:user_id, :game_id, @price);