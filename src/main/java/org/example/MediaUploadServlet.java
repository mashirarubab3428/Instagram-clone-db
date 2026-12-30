package org.example;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.Part;

import java.io.File;
import java.io.IOException;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.Timestamp;

@WebServlet("/MediaUploadServlet")
@MultipartConfig(
        fileSizeThreshold = 1024 * 1024 * 2,
        maxFileSize = 1024 * 1024 * 60,
        maxRequestSize = 1024 * 1024 * 70
)
public class MediaUploadServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        if (request.getSession().getAttribute("user_id") == null) {
            response.sendRedirect("login.jsp");
            return;
        }

        int userId = (int) request.getSession().getAttribute("user_id");
        String uploadMode = request.getParameter("upload_mode");

        Part filePart = request.getPart("media_file");
        String dbFilePath = null;
        String detectedType = "image";

        if (filePart != null && filePart.getSize() > 0) {
            String origName = Paths.get(filePart.getSubmittedFileName()).getFileName().toString();
            String savedName = System.currentTimeMillis() + "_" + origName;

            // Save permanently outside Tomcat's temporary webapps directory
            String uploadDirPath = "C:/insta_uploads";
            File dir = new File(uploadDirPath);
            if (!dir.exists()) dir.mkdirs();

            filePart.write(uploadDirPath + File.separator + savedName);
            dbFilePath = "media/" + savedName;
            if (filePart.getContentType() != null && filePart.getContentType().startsWith("video/")) {
                detectedType = "video";
            }
        }

        try (Connection conn = DBConfig.getConnection()) {
            if ("post".equals(uploadMode) && dbFilePath != null) {
                String postType = request.getParameter("post_type");
                String caption = request.getParameter("caption");
                String moodTag = request.getParameter("mood_tag");
                if (moodTag == null || moodTag.trim().isEmpty()) moodTag = "Chill";

                String unlockRaw = request.getParameter("unlock_at");
                Timestamp unlockTimestamp = null;
                if (unlockRaw != null && !unlockRaw.trim().isEmpty()) {
                    unlockTimestamp = Timestamp.valueOf(unlockRaw.replace("T", " ") + ":00");
                }

                String maxViewsRaw = request.getParameter("max_views");
                Integer maxViews = null;
                if (maxViewsRaw != null && !maxViewsRaw.trim().isEmpty()) {
                    int parsed = Integer.parseInt(maxViewsRaw.trim());
                    if (parsed > 0) maxViews = parsed;
                }

                PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO posts (user_id, media_type, media_url, caption, mood_tag, unlock_at, max_views) VALUES (?, ?, ?, ?, ?, ?, ?)"
                );
                ps.setInt(1, userId);
                ps.setString(2, postType);
                ps.setString(3, dbFilePath);
                ps.setString(4, caption);
                ps.setString(5, moodTag);
                if (unlockTimestamp != null) ps.setTimestamp(6, unlockTimestamp);
                else ps.setNull(6, java.sql.Types.TIMESTAMP);

                if (maxViews != null) ps.setInt(7, maxViews);
                else ps.setNull(7, java.sql.Types.INTEGER);

                ps.executeUpdate();
                response.sendRedirect("feed.jsp");

            } else if ("story".equals(uploadMode) && dbFilePath != null) {
                PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO stories (user_id, media_url, media_type, expires_at) VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL 24 HOUR))"
                );
                ps.setInt(1, userId);
                ps.setString(2, dbFilePath);
                ps.setString(3, detectedType);
                ps.executeUpdate();
                response.sendRedirect("feed.jsp");

            } else if ("profile".equals(uploadMode)) {
                String fullName = request.getParameter("full_name");
                String bio = request.getParameter("bio");
                String skills = request.getParameter("skills");
                if (skills == null || skills.trim().isEmpty()) skills = "Java, MySQL, Web Design";

                if (dbFilePath != null) {
                    PreparedStatement ps = conn.prepareStatement(
                            "UPDATE users SET full_name = ?, bio = ?, skills = ?, avatar = ? WHERE user_id = ?"
                    );
                    ps.setString(1, fullName);
                    ps.setString(2, bio);
                    ps.setString(3, skills.trim());
                    ps.setString(4, dbFilePath);
                    ps.setInt(5, userId);
                    ps.executeUpdate();
                } else {
                    PreparedStatement ps = conn.prepareStatement(
                            "UPDATE users SET full_name = ?, bio = ?, skills = ? WHERE user_id = ?"
                    );
                    ps.setString(1, fullName);
                    ps.setString(2, bio);
                    ps.setString(3, skills.trim());
                    ps.setInt(4, userId);
                    ps.executeUpdate();
                }
                response.sendRedirect("account.jsp");
            }
        } catch (Exception e) {
            e.printStackTrace();
            response.getWriter().println("Upload Error: " + e.getMessage());
        }
    }
}
