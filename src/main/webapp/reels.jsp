<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, org.example.DBConfig" %>
<%
    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }
    int currentUserId = (int) session.getAttribute("user_id");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Reels • Instagram</title>
    <link rel="stylesheet" href="app.css">
    <link rel="stylesheet" href="https://cloudflare.com">
    <style>
        .reels-scroll {
            margin-left: 244px;
            width: calc(100% - 244px);
            height: 100vh;
            overflow-y: scroll;
            scroll-snap-type: y mandatory;
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 24px;
            padding: 20px 0;
            scrollbar-width: none;
        }
        .reels-scroll::-webkit-scrollbar { display: none; }
        .reel-unit {
            scroll-snap-align: center;
            display: flex;
            align-items: flex-end;
            gap: 16px;
            height: 88vh;
            flex-shrink: 0;
        }
        .reel-player {
            position: relative;
            width: 390px;
            height: 100%;
            background: #121212;
            border-radius: 12px;
            overflow: hidden;
            border: 1px solid #262626;
        }
        .reel-player video { width: 100%; height: 100%; object-fit: cover; cursor: pointer; }
        .reel-meta {
            position: absolute;
            bottom: 0; left: 0; right: 0;
            padding: 20px 16px;
            background: linear-gradient(transparent, rgba(0,0,0,0.85));
        }
        .reel-actions {
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 20px;
            padding-bottom: 12px;
        }
        .reel-act-item { display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 12px; cursor: pointer; }
        .reel-act-item i { font-size: 24px; }
    </style>
</head>
<body>

    <jsp:include page="nav.jsp" />

    <div class="reels-scroll">
        <%
            try (Connection conn = DBConfig.getConnection()) {
                String sql = "SELECT p.*, u.username, u.avatar, " +
                             "(SELECT COUNT(*) FROM likes l WHERE l.post_id = p.post_id) AS like_cnt, " +
                             "(SELECT COUNT(*) FROM comments c WHERE c.post_id = p.post_id) AS cmt_cnt, " +
                             "(SELECT COUNT(*) FROM likes l WHERE l.post_id = p.post_id AND l.user_id = ?) AS is_liked " +
                             "FROM posts p JOIN users u ON p.user_id = u.user_id " +
                             "WHERE p.media_type = 'reel' OR p.media_url LIKE '%.mp4' ORDER BY p.created_at DESC";
                PreparedStatement ps = conn.prepareStatement(sql);
                ps.setInt(1, currentUserId);
                ResultSet rs = ps.executeQuery();

                while (rs.next()) {
                    int postId = rs.getInt("post_id");
                    boolean isLiked = rs.getInt("is_liked") > 0;
        %>
        <div class="reel-unit">
            <div class="reel-player">
                <video src="<%= rs.getString("media_url") %>" loop muted playsinline onclick="this.paused ? this.play() : this.pause()"></video>
                <div class="reel-meta">
                    <div style="display:flex; align-items:center; gap:10px; margin-bottom:8px;">
                        <img src="<%= rs.getString("avatar") %>" style="width:32px; height:32px; border-radius:50%; object-fit:cover;" alt="u">
                        <strong><%= rs.getString("username") %></strong>
                    </div>
                    <div style="font-size:14px;"><%= rs.getString("caption") != null ? rs.getString("caption") : "" %></div>
                </div>
            </div>

            <div class="reel-actions">
                <div class="reel-act-item">
                    <form action="handler.jsp" method="post">
                        <input type="hidden" name="action" value="like">
                        <input type="hidden" name="post_id" value="<%= postId %>">
                        <input type="hidden" name="redirect" value="reels.jsp">
                        <button type="submit" class="icon-submit">
                            <i class="<%= isLiked ? "fa-solid liked" : "fa-regular" %> fa-heart"></i>
                        </button>
                    </form>
                    <span><%= rs.getInt("like_cnt") %></span>
                </div>
                <div class="reel-act-item" onclick="addReelComment(<%= postId %>)">
                    <i class="fa-regular fa-comment"></i>
                    <span><%= rs.getInt("cmt_cnt") %></span>
                </div>
                <div class="reel-act-item" onclick="toggleMuteReel(this)">
                    <i class="fa-solid fa-volume-xmark"></i>
                    <span>Audio</span>
                </div>
            </div>
        </div>
        <%
                }
            } catch (Exception e) {
                out.println("<p style='color:red;'>Reels Error: " + e.getMessage() + "</p>");
            }
        %>
    </div>

    <form id="reelCmtForm" action="handler.jsp" method="post" style="display:none;">
        <input type="hidden" name="action" value="comment">
        <input type="hidden" name="post_id" id="rPostId">
        <input type="hidden" name="comment_text" id="rCmtText">
        <input type="hidden" name="redirect" value="reels.jsp">
    </form>

    <script>
        const vids = document.querySelectorAll('.reel-player video');
        const obs = new IntersectionObserver(entries => {
            entries.forEach(en => en.isIntersecting ? en.target.play() : en.target.pause());
        }, { threshold: 0.7 });
        vids.forEach(v => obs.observe(v));

        function toggleMuteReel(el) {
            const v = el.closest('.reel-unit').querySelector('video');
            v.muted = !v.muted;
            el.querySelector('i').className = v.muted ? 'fa-solid fa-volume-xmark' : 'fa-solid fa-volume-high';
        }
        function addReelComment(id) {
            const txt = prompt("Add a comment:");
            if (txt && txt.trim()) {
                document.getElementById('rPostId').value = id;
                document.getElementById('rCmtText').value = txt.trim();
                document.getElementById('reelCmtForm').submit();
            }
        }
    </script>

</body>
</html>
