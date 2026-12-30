package org.example;

import java.sql.Connection;
import java.sql.DriverManager;

public class DBConfig {
    public static Connection getConnection() throws Exception {
        Class.forName("com.mysql.cj.jdbc.Driver");
        return DriverManager.getConnection(
                "jdbc:mysql://localhost:3306/instagram_clone_db?useSSL=false&allowPublicKeyRetrieval=true",
                "root",
                "Kali123@"
        );
    }
}
