<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, org.example.DBConfig" %>
<%
    String action = request.getParameter("action");
    if ("logout".equals(action)) {
        session.invalidate();
        response.sendRedirect("login.jsp");
        return;
    }

    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }

    int currentUserId = (int) session.getAttribute("user_id");
    String redirect = request.getParameter("redirect");
    if (redirect == null || redirect.trim().isEmpty()) redirect = "feed.jsp";

    try (Connection conn = DBConfig.getConnection()) {
        if ("like".equals(action)) {
            int postId = Integer.parseInt(request.getParameter("post_id"));
            PreparedStatement chk = conn.prepareStatement("SELECT 1 FROM likes WHERE user_id=? AND post_id=?");
            chk.setInt(1, currentUserId);
            chk.setInt(2, postId);
            if (chk.executeQuery().next()) {
                PreparedStatement del = conn.prepareStatement("DELETE FROM likes WHERE user_id=? AND post_id=?");
                del.setInt(1, currentUserId);
                del.setInt(2, postId);
                del.executeUpdate();
            } else {
                PreparedStatement ins = conn.prepareStatement("INSERT INTO likes (user_id, post_id) VALUES (?, ?)");
                ins.setInt(1, currentUserId);
                ins.setInt(2, postId);
                ins.executeUpdate();
            }

        } else if ("comment".equals(action)) {
            int postId = Integer.parseInt(request.getParameter("post_id"));
            String text = request.getParameter("comment_text");
            if (text != null && !text.trim().isEmpty()) {
                PreparedStatement ins = conn.prepareStatement("INSERT INTO comments (post_id, user_id, comment_text) VALUES (?, ?, ?)");
                ins.setInt(1, postId);
                ins.setInt(2, currentUserId);
                ins.setString(3, text.trim());
                ins.executeUpdate();
            }

        } else if ("follow".equals(action)) {
            int targetId = Integer.parseInt(request.getParameter("target_id"));
            if (targetId != currentUserId) {
                PreparedStatement chk = conn.prepareStatement("SELECT 1 FROM follows WHERE follower_id=? AND following_id=?");
                chk.setInt(1, currentUserId);
                chk.setInt(2, targetId);
                if (chk.executeQuery().next()) {
                    PreparedStatement del = conn.prepareStatement("DELETE FROM follows WHERE follower_id=? AND following_id=?");
                    del.setInt(1, currentUserId);
                    del.setInt(2, targetId);
                    del.executeUpdate();
                } else {
                    PreparedStatement ins = conn.prepareStatement("INSERT INTO follows (follower_id, following_id) VALUES (?, ?)");
                    ins.setInt(1, currentUserId);
                    ins.setInt(2, targetId);
                    ins.executeUpdate();
                }
            }

        } else if ("endorse".equals(action)) {
            int targetId = Integer.parseInt(request.getParameter("target_id"));
            String skillName = request.getParameter("skill_name");

            if (targetId != currentUserId && skillName != null && !skillName.trim().isEmpty()) {
                PreparedStatement chk = conn.prepareStatement(
                    "SELECT 1 FROM skill_endorsements WHERE endorser_id=? AND target_user_id=? AND skill_name=?"
                );
                chk.setInt(1, currentUserId);
                chk.setInt(2, targetId);
                chk.setString(3, skillName.trim());

                if (chk.executeQuery().next()) {
                    PreparedStatement del = conn.prepareStatement(
                        "DELETE FROM skill_endorsements WHERE endorser_id=? AND target_user_id=? AND skill_name=?"
                    );
                    del.setInt(1, currentUserId);
                    del.setInt(2, targetId);
                    del.setString(3, skillName.trim());
                    del.executeUpdate();
                } else {
                    PreparedStatement ins = conn.prepareStatement(
                        "INSERT INTO skill_endorsements (endorser_id, target_user_id, skill_name) VALUES (?, ?, ?)"
                    );
                    ins.setInt(1, currentUserId);
                    ins.setInt(2, targetId);
                    ins.setString(3, skillName.trim());
                    ins.executeUpdate();
                }
            }

        } else if ("delete_post".equals(action)) {
            int postId = Integer.parseInt(request.getParameter("post_id"));
            PreparedStatement del = conn.prepareStatement("DELETE FROM posts WHERE post_id = ? AND user_id = ?");
            del.setInt(1, postId);
            del.setInt(2, currentUserId);
            del.executeUpdate();

        } else if ("like_story".equals(action)) {
            int storyId = Integer.parseInt(request.getParameter("story_id"));
            PreparedStatement chk = conn.prepareStatement("SELECT 1 FROM story_likes WHERE story_id=? AND user_id=?");
            chk.setInt(1, storyId);
            chk.setInt(2, currentUserId);
            if (chk.executeQuery().next()) {
                PreparedStatement del = conn.prepareStatement("DELETE FROM story_likes WHERE story_id=? AND user_id=?");
                del.setInt(1, storyId);
                del.setInt(2, currentUserId);
                del.executeUpdate();
            } else {
                PreparedStatement ins = conn.prepareStatement("INSERT INTO story_likes (story_id, user_id) VALUES (?, ?)");
                ins.setInt(1, storyId);
                ins.setInt(2, currentUserId);
                ins.executeUpdate();
            }

        } else if ("reply_story".equals(action)) {
            int receiverId = Integer.parseInt(request.getParameter("receiver_id"));
            String replyText = request.getParameter("reply_text");
            if (replyText != null && !replyText.trim().isEmpty()) {
                PreparedStatement ins = conn.prepareStatement(
                    "INSERT INTO messages (sender_id, receiver_id, message_text) VALUES (?, ?, ?)"
                );
                ins.setInt(1, currentUserId);
                ins.setInt(2, receiverId);
                ins.setString(3, "Replied to your story: " + replyText.trim());
                ins.executeUpdate();
            }

        } else if ("delete_story".equals(action)) {
            int storyId = Integer.parseInt(request.getParameter("story_id"));
            PreparedStatement del = conn.prepareStatement("DELETE FROM stories WHERE story_id=? AND user_id=?");
            del.setInt(1, storyId);
            del.setInt(2, currentUserId);
            del.executeUpdate();
        }

        response.sendRedirect(redirect);
    } catch (Exception e) {
        out.println("<h3 style='color:red; font-family:sans-serif;'>Action Error: " + e.getMessage() + "</h3>");
        e.printStackTrace(new java.io.PrintWriter(out));
    }
%>
