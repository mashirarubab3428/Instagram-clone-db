<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, org.example.DBConfig" %>
<%
    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }
    int currentUserId = (int) session.getAttribute("user_id");
    int profileId = currentUserId;
    if (request.getParameter("user_id") != null) {
        try { profileId = Integer.parseInt(request.getParameter("user_id")); } catch (Exception ignored) {}
    }

    // Bulletproof 1x1 dark-grey PNG data URI fallback (works 100% offline with zero broken icons)
    String defaultAvatar = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==";

    String uname = "", fname = "", bio = "", avatar = defaultAvatar, skillsRaw = "Java, MySQL, Web Design";
    int postCnt = 0, flwrCnt = 0, flwngCnt = 0;
    boolean isFollowing = false;
    List<Map<String, String>> posts = new ArrayList<>();
    List<Map<String, String>> followers = new ArrayList<>();
    List<Map<String, String>> following = new ArrayList<>();
    Map<String, Integer> endorsementCounts = new HashMap<>();
    Set<String> myEndorsedSkills = new HashSet<>();

    try (Connection conn = DBConfig.getConnection()) {
        PreparedStatement uPs = conn.prepareStatement("SELECT * FROM users WHERE user_id = ?");
        uPs.setInt(1, profileId);
        ResultSet uRs = uPs.executeQuery();
        if (uRs.next()) {
            uname = uRs.getString("username");
            fname = uRs.getString("full_name");
            bio = uRs.getString("bio");
            String dbAvatar = uRs.getString("avatar");
            if (dbAvatar != null && dbAvatar.startsWith("media/")) {
                avatar = dbAvatar;
            }
            if (uRs.getString("skills") != null && !uRs.getString("skills").trim().isEmpty()) {
                skillsRaw = uRs.getString("skills");
            }
        }

        PreparedStatement eCntPs = conn.prepareStatement(
            "SELECT skill_name, COUNT(*) AS cnt FROM skill_endorsements WHERE target_user_id = ? GROUP BY skill_name"
        );
        eCntPs.setInt(1, profileId);
        ResultSet eCntRs = eCntPs.executeQuery();
        while (eCntRs.next()) {
            endorsementCounts.put(eCntRs.getString("skill_name"), eCntRs.getInt("cnt"));
        }

        PreparedStatement myEndPs = conn.prepareStatement(
            "SELECT skill_name FROM skill_endorsements WHERE endorser_id = ? AND target_user_id = ?"
        );
        myEndPs.setInt(1, currentUserId);
        myEndPs.setInt(2, profileId);
        ResultSet myEndRs = myEndPs.executeQuery();
        while (myEndRs.next()) {
            myEndorsedSkills.add(myEndRs.getString("skill_name"));
        }

        PreparedStatement cPs = conn.prepareStatement(
            "SELECT (SELECT COUNT(*) FROM posts WHERE user_id=?), " +
            "(SELECT COUNT(*) FROM follows WHERE following_id=?), " +
            "(SELECT COUNT(*) FROM follows WHERE follower_id=?), " +
            "(SELECT COUNT(*) FROM follows WHERE follower_id=? AND following_id=?)"
        );
        cPs.setInt(1, profileId); cPs.setInt(2, profileId); cPs.setInt(3, profileId);
        cPs.setInt(4, currentUserId); cPs.setInt(5, profileId);
        ResultSet cRs = cPs.executeQuery();
        if (cRs.next()) {
            postCnt = cRs.getInt(1);
            flwrCnt = cRs.getInt(2);
            flwngCnt = cRs.getInt(3);
            isFollowing = cRs.getInt(4) > 0;
        }

        PreparedStatement pPs = conn.prepareStatement("SELECT * FROM posts WHERE user_id=? ORDER BY created_at DESC");
        pPs.setInt(1, profileId);
        ResultSet pRs = pPs.executeQuery();
        while (pRs.next()) {
            Map<String, String> m = new HashMap<>();
            m.put("url", pRs.getString("media_url"));
            m.put("type", pRs.getString("media_type"));
            posts.add(m);
        }

        PreparedStatement f1 = conn.prepareStatement("SELECT u.user_id, u.username, u.avatar FROM follows f JOIN users u ON f.follower_id=u.user_id WHERE f.following_id=?");
        f1.setInt(1, profileId);
        ResultSet r1 = f1.executeQuery();
        while (r1.next()) {
            Map<String, String> m = new HashMap<>();
            m.put("id", r1.getString("user_id"));
            m.put("name", r1.getString("username"));
            String pic = r1.getString("avatar");
            m.put("pic", (pic != null && pic.startsWith("media/")) ? pic : defaultAvatar);
            followers.add(m);
        }

        PreparedStatement f2 = conn.prepareStatement("SELECT u.user_id, u.username, u.avatar FROM follows f JOIN users u ON f.following_id=u.user_id WHERE f.follower_id=?");
        f2.setInt(1, profileId);
        ResultSet r2 = f2.executeQuery();
        while (r2.next()) {
            Map<String, String> m = new HashMap<>();
            m.put("id", r2.getString("user_id"));
            m.put("name", r2.getString("username"));
            String pic = r2.getString("avatar");
            m.put("pic", (pic != null && pic.startsWith("media/")) ? pic : defaultAvatar);
            following.add(m);
        }
    } catch (Exception e) { out.println("<p style='color:red;'>" + e.getMessage() + "</p>"); }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title><%= uname %> • Instagram</title>
    <link rel="stylesheet" href="app.css">
    <style>
        .prof-head { display:flex; gap:60px; align-items:center; padding-bottom:36px; border-bottom:1px solid #262626; margin-bottom:20px; }
        .prof-pic { width:145px; height:145px; border-radius:50%; object-fit:cover; background:#262626; }
        .btn-gray { background:#363636; color:#fff; border:none; padding:7px 16px; border-radius:8px; font-weight:600; font-size:14px; cursor:pointer; text-decoration:none; display:inline-flex; align-items:center; gap:6px; }
        .btn-gray:hover { background:#4a4a4a; }
        .grid-3 { display:grid; grid-template-columns:repeat(3, 1fr); gap:4px; }
        .tile { aspect-ratio:1/1; background:#121212; overflow:hidden; }
        .tile img, .tile video { width:100%; height:100%; object-fit:cover; }
        .modal { display:none; position:fixed; inset:0; background:rgba(0,0,0,0.75); justify-content:center; align-items:center; z-index:200; }
        .modal-card { background:#262626; width:380px; border-radius:12px; padding:18px; max-height:420px; overflow-y:auto; }
        .skills-row { display:flex; flex-wrap:wrap; gap:8px; margin-top:4px; }
        .skill-badge {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            background: #161b22;
            border: 1px solid #30363d;
            color: #e6edf3;
            padding: 5px 12px;
            border-radius: 20px;
            font-size: 12px;
            font-weight: 600;
        }
        .skill-badge.endorsed {
            border-color: #0095f6;
            background: rgba(0, 149, 246, 0.14);
            color: #58a6ff;
        }
        .endorse-btn {
            background: #0095f6;
            color: #fff;
            border: none;
            border-radius: 10px;
            padding: 2px 8px;
            font-size: 11px;
            font-weight: 700;
            cursor: pointer;
        }
    </style>
</head>
<body>

    <jsp:include page="nav.jsp" />

    <div class="page-shell">
        <div style="width:100%; max-width:935px;">
            <div class="prof-head">
                <img src="<%= avatar %>" class="prof-pic" onerror="this.src='<%= defaultAvatar %>'" alt="avatar">
                <div style="display:flex; flex-direction:column; gap:14px;">
                    <div style="display:flex; align-items:center; gap:12px; flex-wrap:wrap;">
                        <span style="font-size:20px; margin-right:4px;"><%= uname %></span>
                        <% if (profileId == currentUserId) { %>
                            <button type="button" class="btn-gray" onclick="document.getElementById('editModal').style.display='flex'">Edit profile</button>
                            <a href="upload.jsp" class="btn-gray">+ Create</a>
                            <a href="settings.jsp" class="btn-gray" title="Settings">
                                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#ffffff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                                    <circle cx="12" cy="12" r="3"></circle>
                                    <path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z"></path>
                                </svg>
                                <span>Settings</span>
                            </a>
                        <% } else { %>
                            <form action="handler.jsp" method="post">
                                <input type="hidden" name="action" value="follow">
                                <input type="hidden" name="target_id" value="<%= profileId %>">
                                <input type="hidden" name="redirect" value="account.jsp?user_id=<%= profileId %>">
                                <button type="submit" class="btn-gray" style="background:<%= isFollowing ? "#363636" : "#0095f6" %>;">
                                    <%= isFollowing ? "Following" : "Follow" %>
                                </button>
                            </form>
                        <% } %>
                    </div>

                    <div style="display:flex; gap:34px; font-size:16px;">
                        <span><strong><%= postCnt %></strong> posts</span>
                        <span style="cursor:pointer;" onclick="document.getElementById('flwrModal').style.display='flex'"><strong><%= flwrCnt %></strong> followers</span>
                        <span style="cursor:pointer;" onclick="document.getElementById('flwngModal').style.display='flex'"><strong><%= flwngCnt %></strong> following</span>
                    </div>

                    <div style="font-size:14px; line-height:1.4;">
                        <div style="font-weight:600;"><%= fname %></div>
                        <div><%= bio %></div>
                    </div>

                    <!-- Feature #5: Skill-Verified Endorsement Badges -->
                    <div class="skills-row">
                        <%
                            for (String rawSkill : skillsRaw.split(",")) {
                                String s = rawSkill.trim();
                                if (s.isEmpty()) continue;
                                int cnt = endorsementCounts.getOrDefault(s, 0);
                                boolean alreadyEndorsed = myEndorsedSkills.contains(s);
                        %>
                        <div class="skill-badge <%= alreadyEndorsed ? "endorsed" : "" %>">
                            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="#38bdf8" stroke-width="2.2">
                                <circle cx="12" cy="8" r="7"></circle>
                                <polyline points="8.21 13.89 7 23 12 20 17 23 15.79 13.88"></polyline>
                            </svg>
                            <span><%= s %></span>
                            <span style="background:#262626; padding:1px 7px; border-radius:10px; font-size:11px;"><%= cnt %></span>
                            <% if (profileId != currentUserId) { %>
                                <form action="handler.jsp" method="post" style="display:inline;">
                                    <input type="hidden" name="action" value="endorse">
                                    <input type="hidden" name="target_id" value="<%= profileId %>">
                                    <input type="hidden" name="skill_name" value="<%= s %>">
                                    <input type="hidden" name="redirect" value="account.jsp?user_id=<%= profileId %>">
                                    <button type="submit" class="endorse-btn" style="background:<%= alreadyEndorsed ? "#363636" : "#0095f6" %>;">
                                        <%= alreadyEndorsed ? "✓" : "+ Endorse" %>
                                    </button>
                                </form>
                            <% } %>
                        </div>
                        <% } %>
                    </div>
                </div>
            </div>

            <div class="grid-3">
                <% for (Map<String, String> p : posts) {
                    String u = p.get("url");
                    boolean isVid = "reel".equalsIgnoreCase(p.get("type")) || u.endsWith(".mp4");
                %>
                <div class="tile">
                    <% if (isVid) { %>
                        <video src="<%= u %>" muted loop playsinline onmouseover="this.play()" onmouseout="this.pause()"></video>
                    <% } else { %>
                        <img src="<%= u %>" alt="post">
                    <% } %>
                </div>
                <% } %>
            </div>
        </div>
    </div>

    <!-- Edit Profile Modal -->
    <div class="modal" id="editModal" onclick="if(event.target===this) this.style.display='none'">
        <div class="modal-card">
            <h3 style="margin-bottom:14px;">Edit Profile</h3>
            <form action="MediaUploadServlet" method="post" enctype="multipart/form-data">
                <input type="hidden" name="upload_mode" value="profile">
                <label style="font-size:12px; color:#a8a8a8;">Full Name</label>
                <input type="text" name="full_name" class="field" value="<%= fname %>" required>
                <label style="font-size:12px; color:#a8a8a8;">Bio</label>
                <textarea name="bio" rows="2" class="field"><%= bio %></textarea>
                <label style="font-size:12px; color:#38bdf8; font-weight:600;">Top Skills (comma-separated for endorsements)</label>
                <input type="text" name="skills" class="field" value="<%= skillsRaw %>" placeholder="e.g. Java, MySQL, UI Design">
                <label style="font-size:12px; color:#a8a8a8; display:block; margin-bottom:6px;">Change Profile Photo</label>
                <input type="file" name="media_file" accept="image/*" style="margin-bottom:14px; font-size:13px;">
                <button type="submit" class="btn-primary">Save Changes</button>
            </form>
        </div>
    </div>

    <!-- Followers Modal -->
    <div class="modal" id="flwrModal" onclick="if(event.target===this) this.style.display='none'">
        <div class="modal-card">
            <h3 style="margin-bottom:14px;">Followers</h3>
            <% for (Map<String, String> u : followers) { %>
                <div class="user-row">
                    <a href="account.jsp?user_id=<%= u.get("id") %>" class="author-link">
                        <img src="<%= u.get("pic") %>" onerror="this.src='<%= defaultAvatar %>'" alt="u"> <span><%= u.get("name") %></span>
                    </a>
                </div>
            <% } %>
        </div>
    </div>

    <!-- Following Modal -->
    <div class="modal" id="flwngModal" onclick="if(event.target===this) this.style.display='none'">
        <div class="modal-card">
            <h3 style="margin-bottom:14px;">Following</h3>
            <% for (Map<String, String> u : following) { %>
                <div class="user-row">
                    <a href="account.jsp?user_id=<%= u.get("id") %>" class="author-link">
                        <img src="<%= u.get("pic") %>" onerror="this.src='<%= defaultAvatar %>'" alt="u"> <span><%= u.get("name") %></span>
                    </a>
                </div>
            <% } %>
        </div>
    </div>

</body>
</html>
