-- Users
CREATE TABLE Users (
    user_id INT PRIMARY KEY,
    name VARCHAR(100),
    age INT
);

-- Movies
CREATE TABLE Movies (
    movie_id INT PRIMARY KEY,
    title VARCHAR(255),
    genre VARCHAR(100)
);

-- Ratings
CREATE TABLE Ratings (
    user_id INT,
    movie_id INT,
    rating FLOAT,
    PRIMARY KEY (user_id, movie_id)
);

-- Watch History
CREATE TABLE Watch_History (
    user_id INT,
    movie_id INT,
    watch_id INT PRIMARY KEY,
    watch_date DATE,
    FOREIGN KEY (user_id) REFERENCES Users(user_id),
    FOREIGN KEY (movie_id) REFERENCES Movies(movie_id)
);