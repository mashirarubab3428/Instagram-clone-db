<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, org.example.DBConfig" %>
<%
    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }
    int currentUserId = (int) session.getAttribute("user_id");
    String currentUsername = (String) session.getAttribute("username");

    String selectedMood = request.getParameter("mood");
    if (selectedMood == null || selectedMood.trim().isEmpty()) {
        selectedMood = "All";
    }

    String defaultAvatar = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==";
    String myAvatar = defaultAvatar;
    boolean hasMyStory = false;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Instagram</title>
    <link rel="stylesheet" href="app.css">
    <style>
        .mood-bar {
            display: flex;
            gap: 8px;
            padding: 8px 0 18px;
            overflow-x: auto;
            scrollbar-width: none;
            border-bottom: 1px solid #262626;
            margin-bottom: 18px;
        }
        .mood-pill {
            padding: 7px 14px;
            border-radius: 20px;
            background: #1a1a1a;
            border: 1px solid #363636;
            color: #f5f5f5;
            font-size: 13px;
            font-weight: 600;
            text-decoration: none;
            white-space: nowrap;
        }
        .mood-pill.active {
            background: #0095f6;
            border-color: #0095f6;
            color: #fff;
        }
        .post-vibe-badge {
            font-size: 11px;
            font-weight: 600;
            padding: 3px 10px;
            border-radius: 12px;
            background: #1f1f1f;
            color: #0095f6;
            border: 1px solid #333;
        }
        .capsule-locked-card {
            width: 100%;
            height: 100%;
            background: radial-gradient(circle at center, #1e293b 0%, #090d16 100%);
            display: flex;
            flex-direction: column;
            justify-content: center;
            align-items: center;
            text-align: center;
            padding: 24px;
            gap: 12px;
        }
        .burned-card {
            width: 100%;
            height: 100%;
            background: radial-gradient(circle at center, #3b0d18 0%, #0d0507 100%);
            display: flex;
            flex-direction: column;
            justify-content: center;
            align-items: center;
            text-align: center;
            padding: 24px;
            gap: 10px;
        }
        .countdown-timer {
            font-family: monospace;
            font-size: 22px;
            font-weight: 700;
            color: #38bdf8;
            background: rgba(0, 149, 246, 0.12);
            border: 1px solid rgba(56, 189, 248, 0.35);
            padding: 8px 18px;
            border-radius: 10px;
            letter-spacing: 1px;
        }
        .action-bar {
            display: flex;
            justify-content: space-between;
            align-items: center;
            padding: 12px 0 8px;
            min-height: 44px;
        }
        .action-left {
            display: flex;
            align-items: center;
            gap: 16px;
        }
        .svg-action-btn {
            background: none;
            border: none;
            padding: 0;
            cursor: pointer;
            display: flex;
            align-items: center;
            transition: transform 0.15s ease;
        }
        .svg-action-btn:hover {
            transform: scale(1.12);
        }
        .del-post-btn {
            background: rgba(244, 63, 94, 0.12);
            border: 1px solid rgba(244, 63, 94, 0.35);
            color: #fb7185;
            border-radius: 8px;
            padding: 2px 8px;
            font-size: 12px;
            font-weight: 700;
            cursor: pointer;
            margin-left: 4px;
        }
        .del-post-btn:hover {
            background: #e11d48;
            color: #ffffff;
        }
        .my-story-wrap {
            position: relative;
            display: inline-block;
        }
        .add-story-plus {
            position: absolute;
            bottom: 0;
            right: 0;
            width: 20px;
            height: 20px;
            border-radius: 50%;
            background: #0095f6;
            color: #fff;
            border: 2px solid #000;
            font-size: 14px;
            font-weight: 700;
            line-height: 16px;
            text-align: center;
            text-decoration: none;
            z-index: 5;
        }
    </style>
</head>
<body>

    <jsp:include page="nav.jsp" />

    <div class="page-shell">
        <div class="feed-col">
            <%
                try (Connection conn = DBConfig.getConnection()) {
                    PreparedStatement myPs = conn.prepareStatement("SELECT avatar FROM users WHERE user_id = ?");
                    myPs.setInt(1, currentUserId);
                    ResultSet myRs = myPs.executeQuery();
                    if (myRs.next()) {
                        String dbAv = myRs.getString("avatar");
                        if (dbAv != null && dbAv.startsWith("media/")) {
                            myAvatar = dbAv;
                        }
                    }

                    PreparedStatement myStChk = conn.prepareStatement(
                        "SELECT 1 FROM stories WHERE user_id = ? AND expires_at > NOW() LIMIT 1"
                    );
                    myStChk.setInt(1, currentUserId);
                    hasMyStory = myStChk.executeQuery().next();
            %>

            <!-- Stories Bar -->
            <div class="stories-row">
                <div class="story-pill">
                    <div class="my-story-wrap">
                        <a href="<%= hasMyStory ? ("storyView.jsp?user_id=" + currentUserId) : "storyView.jsp?mode=upload" %>" style="text-decoration:none;">
                            <div class="story-circle" style="<%= !hasMyStory ? "background:#262626;" : "" %>">
                                <img src="<%= myAvatar %>" onerror="this.src='<%= defaultAvatar %>'" alt="Your Story">
                            </div>
                        </a>
                        <a href="storyView.jsp?mode=upload" class="add-story-plus" title="Add to Story">+</a>
                    </div>
                    <span class="story-name">Your story</span>
                </div>
                <%
                    Statement st = conn.createStatement();
                    ResultSet uRs = st.executeQuery("SELECT user_id, username, avatar FROM users WHERE is_active = TRUE LIMIT 10");
                    while (uRs.next()) {
                        int uid = uRs.getInt("user_id");
                        if (uid == currentUserId) continue;
                        String sName = uRs.getString("username");
                        String sAvatar = uRs.getString("avatar");
                        if (sAvatar == null || !sAvatar.startsWith("media/")) {
                            sAvatar = defaultAvatar;
                        }
                %>
                <a href="storyView.jsp?user_id=<%= uid %>" class="story-pill">
                    <div class="story-circle">
                        <img src="<%= sAvatar %>" onerror="this.src='<%= defaultAvatar %>'" alt="<%= sName %>">
                    </div>
                    <span class="story-name"><%= sName %></span>
                </a>
                <% } %>
            </div>

            <!-- Mood / Focus Feed Filter Bar -->
            <div class="mood-bar">
                <%
                    String[] moods = {"All", "Study / Tech", "Travel", "Creative", "Chill"};
                    for (String m : moods) {
                        boolean isActive = m.equalsIgnoreCase(selectedMood);
                        String encodedMood = java.net.URLEncoder.encode(m, "UTF-8");
                %>
                    <a href="feed.jsp?mood=<%= encodedMood %>" class="mood-pill <%= isActive ? "active" : "" %>">
                        <%= m %>
                    </a>
                <% } %>
            </div>

            <!-- Feed Posts, Time Capsules & Self-Destructing Posts -->
            <%
                boolean filterByMood = !"All".equalsIgnoreCase(selectedMood);
                String sql = "SELECT p.*, u.username, u.avatar, u.is_verified, " +
                             "(p.unlock_at IS NOT NULL AND p.unlock_at > NOW()) AS is_locked, " +
                             "(SELECT COUNT(*) FROM likes l WHERE l.post_id = p.post_id) AS like_cnt, " +
                             "(SELECT COUNT(*) FROM likes l WHERE l.post_id = p.post_id AND l.user_id = ?) AS is_liked " +
                             "FROM posts p JOIN users u ON p.user_id = u.user_id " +
                             "WHERE u.is_active = TRUE " +
                             (filterByMood ? "AND p.mood_tag = ? " : "") +
                             "ORDER BY p.created_at DESC";

                PreparedStatement ps = conn.prepareStatement(sql);
                ps.setInt(1, currentUserId);
                if (filterByMood) {
                    ps.setString(2, selectedMood);
                }
                ResultSet rs = ps.executeQuery();

                boolean hasPosts = false;
                while (rs.next()) {
                    hasPosts = true;
                    int postId = rs.getInt("post_id");
                    int authorId = rs.getInt("user_id");
                    String author = rs.getString("username");
                    String avatar = rs.getString("avatar");
                    if (avatar == null || !avatar.startsWith("media/")) {
                        avatar = defaultAvatar;
                    }
                    boolean verified = rs.getBoolean("is_verified");
                    String mediaUrl = rs.getString("media_url");
                    String mediaType = rs.getString("media_type");
                    String moodTag = rs.getString("mood_tag");
                    String caption = rs.getString("caption");
                    boolean isLocked = rs.getBoolean("is_locked");
                    Timestamp unlockAt = rs.getTimestamp("unlock_at");
                    int maxViews = rs.getInt("max_views");
                    boolean hasViewLimit = !rs.wasNull() && maxViews > 0;

                    boolean isBurned = false;
                    int currentViews = 0;
                    if (hasViewLimit && !isLocked) {
                        PreparedStatement vCntPs = conn.prepareStatement("SELECT COUNT(*) FROM post_views WHERE post_id = ?");
                        vCntPs.setInt(1, postId);
                        ResultSet vCntRs = vCntPs.executeQuery();
                        if (vCntRs.next()) currentViews = vCntRs.getInt(1);

                        PreparedStatement hasViewedPs = conn.prepareStatement("SELECT 1 FROM post_views WHERE post_id = ? AND user_id = ?");
                        hasViewedPs.setInt(1, postId);
                        hasViewedPs.setInt(2, currentUserId);
                        boolean alreadyViewed = hasViewedPs.executeQuery().next();

                        if (authorId != currentUserId && !alreadyViewed) {
                            if (currentViews >= maxViews) {
                                isBurned = true;
                            } else {
                                PreparedStatement insView = conn.prepareStatement("INSERT IGNORE INTO post_views (post_id, user_id) VALUES (?, ?)");
                                insView.setInt(1, postId);
                                insView.setInt(2, currentUserId);
                                insView.executeUpdate();
                                currentViews++;
                            }
                        } else if (authorId != currentUserId && currentViews > maxViews) {
                            isBurned = true;
                        }
                    }

                    int likeCount = rs.getInt("like_cnt");
                    boolean isLiked = rs.getInt("is_liked") > 0;
                    boolean isVideo = "reel".equalsIgnoreCase(mediaType) ||
                                      (mediaUrl != null && (mediaUrl.endsWith(".mp4") || mediaUrl.endsWith(".webm")));
            %>
            <div class="post-box">
                <div class="post-top">
                    <a href="account.jsp?user_id=<%= authorId %>" class="author-link">
                        <img src="<%= avatar %>" onerror="this.src='<%= defaultAvatar %>'" alt="<%= author %>">
                        <span><%= author %></span>
                        <% if (verified) { %>
                            <svg width="14" height="14" viewBox="0 0 24 24" fill="#0095f6"><path d="M12 2L14.8 4.4L18.5 4.2L19.8 7.7L22.8 9.9L21.9 13.5L22.8 17.1L19.8 19.3L18.5 22.8L14.8 22.6L12 25L9.2 22.6L5.5 22.8L4.2 19.3L1.2 17.1L2.1 13.5L1.2 9.9L4.2 7.7L5.5 4.2L9.2 4.4L12 2ZM10 17L17 10L15.6 8.6L10 14.2L7.4 11.6L6 13L10 17Z"/></svg>
                        <% } %>
                    </a>
                    <div style="display:flex; gap:6px; align-items:center; flex-wrap:wrap; justify-content:flex-end;">
                        <% if (hasViewLimit) { %>
                            <span class="post-vibe-badge" style="color:#fb7185; border-color:#e11d48;">
                                🔥 <%= Math.min(currentViews, maxViews) %>/<%= maxViews %> views
                            </span>
                        <% } %>
                        <% if (unlockAt != null) { %>
                            <span class="post-vibe-badge" style="color:#38bdf8; border-color:#0284c7;">
                                ⏳ Time Capsule
                            </span>
                        <% } %>
                        <span class="post-vibe-badge"><%= moodTag != null ? moodTag : "Chill" %></span>

                        <% if (authorId == currentUserId) { %>
                            <form action="handler.jsp" method="post" style="display:inline;" onsubmit="return confirm('Delete this post permanently?');">
                                <input type="hidden" name="action" value="delete_post">
                                <input type="hidden" name="post_id" value="<%= postId %>">
                                <input type="hidden" name="redirect" value="feed.jsp?mood=<%= java.net.URLEncoder.encode(selectedMood, "UTF-8") %>">
                                <button type="submit" class="del-post-btn" title="Delete Post">✕</button>
                            </form>
                        <% } %>
                    </div>
                </div>

                <div class="media-frame">
                    <% if (isLocked && unlockAt != null) { %>
                        <div class="capsule-locked-card">
                            <svg width="44" height="44" viewBox="0 0 24 24" fill="none" stroke="#38bdf8" stroke-width="2"><rect x="3" y="11" width="18" height="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/></svg>
                            <h3 style="font-size:18px;">Time-Capsule Post Locked</h3>
                            <p style="color:#94a3b8; font-size:13px; max-width:300px;">
                                Scheduled by <strong>@<%= author %></strong>. Unlocks automatically in:
                            </p>
                            <div class="countdown-timer" data-unlock="<%= unlockAt.getTime() %>">Loading...</div>
                            <span style="font-size:12px; color:#64748b;">Unlocks at: <%= unlockAt.toString() %></span>
                        </div>
                    <% } else if (isBurned) { %>
                        <div class="burned-card">
                            <div style="font-size:42px;">🔥</div>
                            <h3 style="font-size:18px; color:#fda4af;">Post Self-Destructed</h3>
                            <p style="color:#fecdd3; font-size:13px; max-width:290px;">
                                This exclusive post by <strong>@<%= author %></strong> reached its limit of <strong><%= maxViews %> views</strong> and vanished.
                            </p>
                        </div>
                    <% } else if (isVideo) { %>
                        <video src="<%= mediaUrl %>" autoplay muted loop controls playsinline></video>
                    <% } else { %>
                        <img src="<%= mediaUrl %>" alt="Post">
                    <% } %>
                </div>

                <div class="action-bar">
                    <div class="action-left">
                        <form action="handler.jsp" method="post" style="display:inline; line-height:0;">
                            <input type="hidden" name="action" value="like">
                            <input type="hidden" name="post_id" value="<%= postId %>">
                            <input type="hidden" name="redirect" value="feed.jsp?mood=<%= java.net.URLEncoder.encode(selectedMood, "UTF-8") %>">
                            <button type="submit" class="svg-action-btn" title="<%= isLiked ? "Unlike" : "Like" %>">
                                <% if (isLiked) { %>
                                    <svg width="24" height="24" viewBox="0 0 24 24" fill="#ff3040">
                                        <path d="M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z"/>
                                    </svg>
                                <% } else { %>
                                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#f5f5f5" stroke-width="2">
                                        <path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78l1.06 1.06L12 21.23l7.78-7.78 1.06-1.06a5.5 5.5 0 0 0 0-7.78z"/>
                                    </svg>
                                <% } %>
                            </button>
                        </form>

                        <button type="button" class="svg-action-btn" title="Comment"
                                onclick="this.closest('.post-box').querySelector('input[name=comment_text]').focus()">
                            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#f5f5f5" stroke-width="2">
                                <path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/>
                            </svg>
                        </button>

                        <a href="inbox.jsp" class="svg-action-btn" title="Share via DM">
                            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#f5f5f5" stroke-width="2">
                                <line x1="22" y1="2" x2="11" y2="13"></line>
                                <polygon points="22 2 15 22 11 13 2 9 22 2"></polygon>
                            </svg>
                        </a>
                    </div>

                    <button type="button" class="svg-action-btn" title="Save"
                            onclick="const svg=this.querySelector('svg'); svg.setAttribute('fill', svg.getAttribute('fill')==='none' ? '#f5f5f5' : 'none');">
                        <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#f5f5f5" stroke-width="2">
                            <path d="M19 21l-7-5-7 5V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2z"/>
                        </svg>
                    </button>
                </div>

                <div style="font-weight:600; font-size:14px; margin-bottom:6px;"><%= likeCount %> likes</div>
                <div style="font-size:14px; line-height:1.4;">
                    <strong style="margin-right:6px;"><%= author %></strong>
                    <%= (isLocked || isBurned) ? "<em style='color:#94a3b8;'>[Content unavailable]</em>" : (caption != null ? caption : "") %>
                </div>

                <div style="margin-top:6px; font-size:13px; color:#d4d4d4;">
                    <%
                        PreparedStatement cPs = conn.prepareStatement(
                            "SELECT c.comment_text, u.username FROM comments c JOIN users u ON c.user_id = u.user_id WHERE c.post_id = ? ORDER BY c.created_at ASC LIMIT 3"
                        );
                        cPs.setInt(1, postId);
                        ResultSet cRs = cPs.executeQuery();
                        while (cRs.next()) {
                    %>
                        <div style="margin-bottom:3px;"><strong style="color:#fff;"><%= cRs.getString("username") %></strong> <%= cRs.getString("comment_text") %></div>
                    <% } %>
                </div>

                <form action="handler.jsp" method="post" class="comment-bar">
                    <input type="hidden" name="action" value="comment">
                    <input type="hidden" name="post_id" value="<%= postId %>">
                    <input type="hidden" name="redirect" value="feed.jsp?mood=<%= java.net.URLEncoder.encode(selectedMood, "UTF-8") %>">
                    <input type="text" name="comment_text" placeholder="Add a comment..." required>
                    <button type="submit">Post</button>
                </form>
            </div>
            <%
                }
                if (!hasPosts) {
            %>
                <div style="text-align:center; padding:50px 20px; color:#a8a8a8;">
                    <p style="font-size:16px; margin-bottom:10px;">No posts in <strong><%= selectedMood %></strong> mode yet.</p>
                    <a href="upload.jsp" class="btn-primary" style="text-decoration:none; padding:9px 18px; display:inline-block; width:auto;">+ Create First <%= selectedMood %> Post</a>
                </div>
            <% } %>
        </div>

        <!-- Right Suggestions Sidebar -->
        <div class="right-col">
            <div class="user-row" style="margin-bottom:24px;">
                <a href="account.jsp" class="author-link">
                    <img src="<%= myAvatar %>" onerror="this.src='<%= defaultAvatar %>'" style="width:44px; height:44px;" alt="me">
                    <div>
                        <div><%= currentUsername %></div>
                        <div style="color:#a8a8a8; font-weight:400; font-size:13px;">Focus: <%= selectedMood %></div>
                    </div>
                </a>
                <a href="handler.jsp?action=logout" class="mini-btn">Log out</a>
            </div>

            <div style="color:#a8a8a8; font-size:14px; font-weight:600; margin-bottom:14px;">Suggested for you</div>
            <%
                PreparedStatement sPs = conn.prepareStatement(
                    "SELECT u.user_id, u.username, u.full_name, u.avatar, " +
                    "(SELECT COUNT(*) FROM follows f WHERE f.follower_id = ? AND f.following_id = u.user_id) AS is_flw " +
                    "FROM users u WHERE u.user_id != ? AND u.is_active = TRUE LIMIT 5"
                );
                sPs.setInt(1, currentUserId);
                sPs.setInt(2, currentUserId);
                ResultSet sRs = sPs.executeQuery();
                while (sRs.next()) {
                    int tid = sRs.getInt("user_id");
                    String sugUser = sRs.getString("username");
                    String sugAvatar = sRs.getString("avatar");
                    if (sugAvatar == null || !sugAvatar.startsWith("media/")) {
                        sugAvatar = defaultAvatar;
                    }
                    boolean flw = sRs.getInt("is_flw") > 0;
            %>
            <div class="user-row">
                <a href="account.jsp?user_id=<%= tid %>" class="author-link">
                    <img src="<%= sugAvatar %>" onerror="this.src='<%= defaultAvatar %>'" alt="<%= sugUser %>">
                    <div>
                        <div><%= sugUser %></div>
                        <div style="color:#a8a8a8; font-weight:400; font-size:12px;"><%= sRs.getString("full_name") %></div>
                    </div>
                </a>
                <form action="handler.jsp" method="post">
                    <input type="hidden" name="action" value="follow">
                    <input type="hidden" name="target_id" value="<%= tid %>">
                    <input type="hidden" name="redirect" value="feed.jsp?mood=<%= java.net.URLEncoder.encode(selectedMood, "UTF-8") %>">
                    <button type="submit" class="mini-btn" style="color:<%= flw ? "#f5f5f5" : "#0095f6" %>;">
                        <%= flw ? "Following" : "Follow" %>
                    </button>
                </form>
            </div>
            <%
                    }
                } catch (Exception e) {
                    out.println("<p style='color:red;'>Feed Error: " + e.getMessage() + "</p>");
                }
            %>
        </div>
    </div>

    <script>
        function updateCountdowns() {
            const timers = document.querySelectorAll('.countdown-timer');
            const now = Date.now();
            timers.forEach(el => {
                const unlockTime = parseInt(el.dataset.unlock, 10);
                const diff = unlockTime - now;
                if (diff <= 0) {
                    el.innerText = "Unlocking...";
                    setTimeout(() => location.reload(), 800);
                } else {
                    const hrs = Math.floor(diff / (1000 * 60 * 60));
                    const mins = Math.floor((diff % (1000 * 60 * 60)) / (1000 * 60));
                    const secs = Math.floor((diff % (1000 * 60)) / 1000);
                    el.innerText =
                        String(hrs).padStart(2, '0') + "h : " +
                        String(mins).padStart(2, '0') + "m : " +
                        String(secs).padStart(2, '0') + "s";
                }
            });
        }
        if (document.querySelectorAll('.countdown-timer').length > 0) {
            updateCountdowns();
            setInterval(updateCountdowns, 1000);
        }
    </script>

</body>
</html>
