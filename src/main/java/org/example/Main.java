package org.example;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.Statement;

public class Main {
    public static void main(String[] args) {
        String rootUrl = "jdbc:mysql://localhost:3306/?useSSL=false&allowPublicKeyRetrieval=true";
        String user = "root";
        String pass = "Kali123@";

        try (Connection conn = DriverManager.getConnection(rootUrl, user, pass);
             Statement stmt = conn.createStatement()) {

            stmt.executeUpdate("CREATE DATABASE IF NOT EXISTS instagram_clone_db");
            stmt.executeUpdate("USE instagram_clone_db");

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS users (
                    user_id INT AUTO_INCREMENT PRIMARY KEY,
                    username VARCHAR(30) UNIQUE NOT NULL,
                    full_name VARCHAR(100) NOT NULL,
                    email VARCHAR(100) UNIQUE NOT NULL,
                    password VARCHAR(255) NOT NULL,
                    bio VARCHAR(150) DEFAULT 'Hey there! I am using Instagram.',
                    avatar TEXT,
                    skills VARCHAR(150) DEFAULT 'Java, MySQL, Web Design',
                    is_verified BOOLEAN DEFAULT FALSE,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS follows (
                    follower_id INT NOT NULL,
                    following_id INT NOT NULL,
                    PRIMARY KEY (follower_id, following_id),
                    FOREIGN KEY (follower_id) REFERENCES users(user_id) ON DELETE CASCADE,
                    FOREIGN KEY (following_id) REFERENCES users(user_id) ON DELETE CASCADE
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS posts (
                    post_id INT AUTO_INCREMENT PRIMARY KEY,
                    user_id INT NOT NULL,
                    media_type VARCHAR(20) NOT NULL DEFAULT 'photo',
                    media_url VARCHAR(255) NOT NULL,
                    caption TEXT,
                    mood_tag VARCHAR(30) DEFAULT 'Chill',
                    unlock_at TIMESTAMP NULL DEFAULT NULL,
                    max_views INT NULL DEFAULT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS likes (
                    user_id INT NOT NULL,
                    post_id INT NOT NULL,
                    PRIMARY KEY (user_id, post_id),
                    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
                    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS comments (
                    comment_id INT AUTO_INCREMENT PRIMARY KEY,
                    post_id INT NOT NULL,
                    user_id INT NOT NULL,
                    comment_text TEXT NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
                    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS stories (
                    story_id INT AUTO_INCREMENT PRIMARY KEY,
                    user_id INT NOT NULL,
                    media_url VARCHAR(255) NOT NULL,
                    media_type VARCHAR(20) NOT NULL,
                    expires_at TIMESTAMP NOT NULL,
                    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS messages (
                    message_id INT AUTO_INCREMENT PRIMARY KEY,
                    sender_id INT NOT NULL,
                    receiver_id INT NOT NULL,
                    message_text TEXT NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    FOREIGN KEY (sender_id) REFERENCES users(user_id) ON DELETE CASCADE,
                    FOREIGN KEY (receiver_id) REFERENCES users(user_id) ON DELETE CASCADE
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS post_views (
                    post_id INT NOT NULL,
                    user_id INT NOT NULL,
                    viewed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    PRIMARY KEY (post_id, user_id),
                    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
                    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS meeting_rooms (
                    room_id INT AUTO_INCREMENT PRIMARY KEY,
                    room_code VARCHAR(20) UNIQUE NOT NULL,
                    room_title VARCHAR(100) NOT NULL,
                    topic_tag VARCHAR(40) DEFAULT 'Study / Tech',
                    host_id INT NOT NULL,
                    is_active BOOLEAN DEFAULT TRUE,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    FOREIGN KEY (host_id) REFERENCES users(user_id) ON DELETE CASCADE
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS room_notes (
                    note_id INT AUTO_INCREMENT PRIMARY KEY,
                    room_id INT NOT NULL,
                    user_id INT NOT NULL,
                    note_text TEXT NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    FOREIGN KEY (room_id) REFERENCES meeting_rooms(room_id) ON DELETE CASCADE,
                    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
                )
            """);

            stmt.executeUpdate("""
                CREATE TABLE IF NOT EXISTS skill_endorsements (
                    endorser_id INT NOT NULL,
                    target_user_id INT NOT NULL,
                    skill_name VARCHAR(50) NOT NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    PRIMARY KEY (endorser_id, target_user_id, skill_name),
                    FOREIGN KEY (endorser_id) REFERENCES users(user_id) ON DELETE CASCADE,
                    FOREIGN KEY (target_user_id) REFERENCES users(user_id) ON DELETE CASCADE
                )
            """);

            // Seed demo data only if users table is empty
            ResultSet rs = stmt.executeQuery("SELECT COUNT(*) FROM users");
            if (rs.next() && rs.getInt(1) == 0) {
                stmt.executeUpdate("""
                    INSERT INTO users (username, full_name, email, password, bio, avatar, skills, is_verified) VALUES
                    ('vikram_dev', 'Vikram Sharma', 'vikram@insta.com', '1234', 'Full-Stack Java & MySQL Builder 💻', '', 'Java, MySQL, Web Design', TRUE),
                    ('aria.creates', 'Aria Verma', 'aria@insta.com', '1234', 'Photography & Visual Aesthetics 📸', '', 'Photography, UI/UX, Video Editing', TRUE),
                    ('rohan_x', 'Rohan Kapoor', 'rohan@insta.com', '1234', 'Exploring code & design ✨', '', 'Java, React, Problem Solving', FALSE)
                """);

                stmt.executeUpdate("""
                    INSERT INTO posts (user_id, media_type, media_url, caption, mood_tag) VALUES
                    (1, 'photo', 'https://picsum.photos', 'Late night full-stack sprint 🚀 #java #mysql', 'Study / Tech'),
                    (2, 'photo', 'https://picsum.photos', 'Golden hour views 🌅 #photography', 'Travel'),
                    (1, 'reel', 'https://googleapis.com', 'Testing vertical Reels playback! 🔥 #reels', 'Creative')
                """);
            }

            System.out.println("instagram_clone_db initialized successfully!");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}
