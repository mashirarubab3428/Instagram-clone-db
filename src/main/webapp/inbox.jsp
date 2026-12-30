<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, org.example.DBConfig" %>
<%
    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }
    int currentUserId = (int) session.getAttribute("user_id");
    int chatId = 0;
    if (request.getParameter("user_id") != null) {
        try { chatId = Integer.parseInt(request.getParameter("user_id")); } catch (Exception ignored) {}
    }

    if ("POST".equalsIgnoreCase(request.getMethod()) && chatId > 0) {
        String txt = request.getParameter("msg");
        if (txt != null && !txt.trim().isEmpty()) {
            try (Connection conn = DBConfig.getConnection();
                 PreparedStatement ps = conn.prepareStatement("INSERT INTO messages (sender_id, receiver_id, message_text) VALUES (?, ?, ?)")) {
                ps.setInt(1, currentUserId);
                ps.setInt(2, chatId);
                ps.setString(3, txt.trim());
                ps.executeUpdate();
            } catch (Exception ignored) {}
            response.sendRedirect("inbox.jsp?user_id=" + chatId);
            return;
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Inbox • Direct</title>
    <link rel="stylesheet" href="app.css">
    <link rel="stylesheet" href="https://cloudflare.com">
    <style>
        .dm-shell { margin-left:244px; width:calc(100% - 244px); height:100vh; display:flex; }
        .dm-left { width:320px; border-right:1px solid #262626; overflow-y:auto; }
        .dm-right { flex:1; display:flex; flex-direction:column; }
        .bubble { max-width:60%; padding:10px 15px; border-radius:18px; font-size:14px; margin-bottom:8px; }
        .sent { align-self:flex-end; background:#0095f6; color:#fff; }
        .recv { align-self:flex-start; background:#262626; color:#fff; }
    </style>
</head>
<body>

    <jsp:include page="nav.jsp" />

    <div class="dm-shell">
        <% try (Connection conn = DBConfig.getConnection()) { %>
        <div class="dm-left">
            <div style="padding:20px; font-weight:700; border-bottom:1px solid #262626;">Direct Messages</div>
            <%
                PreparedStatement uPs = conn.prepareStatement("SELECT user_id, username, full_name, avatar FROM users WHERE user_id != ?");
                uPs.setInt(1, currentUserId);
                ResultSet uRs = uPs.executeQuery();
                while (uRs.next()) {
                    int uid = uRs.getInt("user_id");
            %>
            <a href="inbox.jsp?user_id=<%= uid %>" class="author-link" style="padding:14px 20px; border-bottom:1px solid #181818;">
                <img src="<%= uRs.getString("avatar") %>" style="width:44px; height:44px;" alt="u">
                <div>
                    <div><%= uRs.getString("full_name") %></div>
                    <div style="color:#a8a8a8; font-weight:400; font-size:12px;">@<%= uRs.getString("username") %></div>
                </div>
            </a>
            <% } %>
        </div>

        <div class="dm-right">
            <% if (chatId == 0) { %>
                <div style="margin:auto; color:#a8a8a8; text-align:center;">
                    <i class="fa-regular fa-paper-plane" style="font-size:48px; margin-bottom:12px;"></i>
                    <p>Select a user on the left to chat.</p>
                </div>
            <% } else { %>
                <div style="flex:1; padding:20px; overflow-y:auto; display:flex; flex-direction:column;">
                    <%
                        PreparedStatement mPs = conn.prepareStatement(
                            "SELECT * FROM messages WHERE (sender_id=? AND receiver_id=?) OR (sender_id=? AND receiver_id=?) ORDER BY created_at ASC"
                        );
                        mPs.setInt(1, currentUserId); mPs.setInt(2, chatId);
                        mPs.setInt(3, chatId); mPs.setInt(4, currentUserId);
                        ResultSet mRs = mPs.executeQuery();
                        while (mRs.next()) {
                            boolean me = mRs.getInt("sender_id") == currentUserId;
                    %>
                        <div class="bubble <%= me ? "sent" : "recv" %>"><%= mRs.getString("message_text") %></div>
                    <% } %>
                </div>
                <form method="post" style="padding:16px; display:flex; gap:10px; border-top:1px solid #262626;">
                    <input type="text" name="msg" class="field" style="margin:0; border-radius:20px;" placeholder="Message..." required>
                    <button type="submit" class="btn-primary" style="width:90px; margin:0; border-radius:20px;">Send</button>
                </form>
            <% } %>
        </div>
        <% } catch (Exception e) { out.println(e.getMessage()); } %>
    </div>

</body>
</html>
