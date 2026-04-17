--1. TOP RATED MOVIES--
SELECT m.movie_id, m.title, AVG(r.rating) AS avg_rating
FROM Ratings r
JOIN Movies m ON r.movie_id = m.movie_id
GROUP BY m.movie_id, m.title
ORDER BY avg_rating DESC
LIMIT 10;


--2. TOP GENRES --
SELECT r.genre, r.avg_rating, w.watched_times
FROM (select m.genre, ROUND(AVG(r.rating), 1) as avg_rating
      FROM Ratings r
      JOIN Movies m
      ON r.movie_id=m.movie_id
      GROUP BY m.genre) r
JOIN ( SELECT m.genre, COUNT(watch_id) as watched_times
       FROM Watch_History w
       JOIN Movies m
       ON m.movie_id=w.movie_id
       GROUP BY m.genre ) w
ON r.genre=w.genre
ORDER BY w.watched_times DESC, r.avg_rating DESC

--3. Recommend movies based on similar users --
SELECT r.movie_id, m.title
FROM Ratings r
JOIN Movies m 
ON r.movie_id = m.movie_id
WHERE r.user_id IN (
    SELECT b.user_id
    FROM Ratings a
    JOIN Ratings b
    ON a.movie_id = b.movie_id
    WHERE a.user_id = 101 AND a.user_id != b.user_id AND a.rating = b.rating
    GROUP BY b.user_id
    HAVING COUNT(*) >= 1
)
AND r.rating >= 4 AND r.movie_id NOT IN (
    SELECT movie_id 
    FROM Ratings 
    WHERE user_id = 101
)
GROUP BY r.movie_id, m.title
ORDER BY COUNT(*) DESC;

--4.Analyze user behavior patterns--
WITH active_status AS (
    SELECT user_id,
    CASE 
        WHEN COUNT(*) >= 6 THEN 'Top Active'
        WHEN COUNT(*) >= 3 THEN 'Active'
        WHEN COUNT(*) >= 1 THEN 'Occasional'
        ELSE 'Inactive'
    END AS active_status
    FROM Watch_History
    WHERE watch_date >= CURRENT_DATE - INTERVAL 30 DAY
    GROUP BY user_id
),

top_genre AS (
    SELECT user_id, genre AS top_genre
    FROM (
        SELECT r.user_id, m.genre,
               COUNT(*) AS count_of_liked_movies,
               ROW_NUMBER() OVER (
                    PARTITION BY r.user_id
                    ORDER BY COUNT(*) DESC
               ) AS rn
        FROM Ratings r
        JOIN Movies m ON r.movie_id = m.movie_id
        WHERE r.rating >= 4
        GROUP BY r.user_id, m.genre
    ) t
    WHERE rn = 1
),

rating_behaviour AS (
    SELECT user_id,
    CASE
        WHEN AVG(rating) >= 4.2 THEN 'Generous'
        WHEN AVG(rating) >= 3.3 THEN 'Moderate'
        WHEN AVG(rating) >= 2.5 THEN 'Balanced'
        ELSE 'Strict'
    END AS rating_behaviour
    FROM Ratings
    GROUP BY user_id
),

watch_behaviour AS (
    SELECT a.user_id,
    CASE
        WHEN a.daily_behaviour = 'Binge' AND b.weekly_behaviour = 'Low' THEN 'Occasional Binge'
        WHEN a.daily_behaviour = 'Binge' AND b.weekly_behaviour = 'High' THEN 'Power Binger'
        WHEN b.weekly_behaviour = 'High' THEN 'Consistent User'
        WHEN b.weekly_behaviour = 'Medium' THEN 'Regular Viewer'
        WHEN a.daily_behaviour = 'Moderate' THEN 'Active Viewer'
        ELSE 'Casual User'
    END AS watch_profile
    FROM
    (
        SELECT user_id,
        CASE
            WHEN MAX(watch_count) >= 5 THEN 'Binge'
            WHEN MAX(watch_count) >= 3 THEN 'Moderate'
            ELSE 'Light'
        END AS daily_behaviour
        FROM (
            SELECT user_id, watch_date, COUNT(*) AS watch_count
            FROM Watch_History
            GROUP BY user_id, watch_date
        ) t
        GROUP BY user_id
    ) a
    JOIN
    (
        SELECT user_id,
        CASE
            WHEN MAX(watch_count) >= 6 THEN 'High'
            WHEN MAX(watch_count) >= 3 THEN 'Medium'
            ELSE 'Low'
        END AS weekly_behaviour
        FROM (
            SELECT user_id, YEARWEEK(watch_date, 1) AS wk, COUNT(*) AS watch_count
            FROM Watch_History
            GROUP BY user_id, YEARWEEK(watch_date, 1)
        ) p
        GROUP BY user_id
    ) b
    ON a.user_id = b.user_id
)

SELECT a.user_id, a.active_status, b.top_genre, c.rating_behaviour, d.watch_profile
FROM active_status a
JOIN top_genre b ON a.user_id = b.user_id
JOIN rating_behaviour c ON a.user_id = c.user_id
JOIN watch_behaviour d ON a.user_id = d.user_id;


--5. TRENDING MOVIES --
SELECT t.movie_id, m.title
FROM (
    SELECT c.movie_id,
        (
            0.7 * (c.current_week_count - COALESCE(p.previous_week_count, 0)) 
            +
            0.3 * (c.current_unique_users - COALESCE(p.previous_unique_users, 0))
        ) AS trend_score
    FROM (
        SELECT movie_id, COUNT(*) AS current_week_count, COUNT(DISTINCT user_id) AS current_unique_users
        FROM Watch_History
        WHERE watch_date >= CURRENT_DATE - INTERVAL 7 DAY
        GROUP BY movie_id
    ) c
    LEFT JOIN (
        SELECT movie_id, COUNT(*) AS previous_week_count, COUNT(DISTINCT user_id) AS previous_unique_users
        FROM Watch_History
        WHERE watch_date >= CURRENT_DATE - INTERVAL 14 DAY
          AND watch_date < CURRENT_DATE - INTERVAL 7 DAY
        GROUP BY movie_id
    ) p
    ON c.movie_id = p.movie_id
) t
JOIN (
    SELECT movie_id, AVG(rating) AS avg_rating
    FROM Ratings
    GROUP BY movie_id
) r
ON t.movie_id = r.movie_id
JOIN Movies m
ON t.movie_id = m.movie_id
WHERE t.trend_score > 0 
AND r.avg_rating >= 3.5;
