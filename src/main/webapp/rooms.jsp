<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, org.example.DBConfig" %>
<%
    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }
    int currentUserId = (int) session.getAttribute("user_id");
    String currentUsername = (String) session.getAttribute("username");

    String activeCode = request.getParameter("code");
    String errorMsg = null;

    // Handle POST actions: create room, end room, or add Q&A note
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String formAction = request.getParameter("form_action");

        try (Connection conn = DBConfig.getConnection()) {
            if ("create_room".equals(formAction)) {
                String title = request.getParameter("room_title");
                String topic = request.getParameter("topic_tag");
                int randomNum = 1000 + new Random().nextInt(9000);
                String generatedCode = "INSTA-" + randomNum;

                PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO meeting_rooms (room_code, room_title, topic_tag, host_id) VALUES (?, ?, ?, ?)"
                );
                ps.setString(1, generatedCode);
                ps.setString(2, title.trim());
                ps.setString(3, topic);
                ps.setInt(4, currentUserId);
                ps.executeUpdate();

                response.sendRedirect("rooms.jsp?code=" + generatedCode);
                return;

            } else if ("end_room".equals(formAction)) {
                int roomId = Integer.parseInt(request.getParameter("room_id"));
                PreparedStatement ps = conn.prepareStatement(
                    "UPDATE meeting_rooms SET is_active = FALSE WHERE room_id = ? AND host_id = ?"
                );
                ps.setInt(1, roomId);
                ps.setInt(2, currentUserId);
                ps.executeUpdate();

                response.sendRedirect("rooms.jsp");
                return;

            } else if ("add_note".equals(formAction)) {
                int roomId = Integer.parseInt(request.getParameter("room_id"));
                String roomCode = request.getParameter("room_code");
                String noteText = request.getParameter("note_text");

                if (noteText != null && !noteText.trim().isEmpty()) {
                    PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO room_notes (room_id, user_id, note_text) VALUES (?, ?, ?)"
                    );
                    ps.setInt(1, roomId);
                    ps.setInt(2, currentUserId);
                    ps.setString(3, noteText.trim());
                    ps.executeUpdate();
                }
                response.sendRedirect("rooms.jsp?code=" + roomCode);
                return;
            }
        } catch (Exception e) {
            errorMsg = "Room Error: " + e.getMessage();
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Live Rooms • Instagram</title>
    <link rel="stylesheet" href="app.css">
    <link rel="stylesheet" href="https://cloudflare.com">
    <style>
        .rooms-wrapper {
            margin-left: 244px;
            width: calc(100% - 244px);
            min-height: 100vh;
            padding: 24px 28px;
        }
        .lobby-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 20px;
            margin-bottom: 30px;
        }
        .panel-card {
            background: #121212;
            border: 1px solid #262626;
            border-radius: 12px;
            padding: 20px;
        }
        .room-item {
            display: flex;
            justify-content: space-between;
            align-items: center;
            background: #121212;
            border: 1px solid #262626;
            border-radius: 12px;
            padding: 16px 20px;
            margin-bottom: 12px;
        }
        .code-pill {
            font-family: monospace;
            background: rgba(0, 149, 246, 0.15);
            color: #38bdf8;
            border: 1px solid rgba(56, 189, 248, 0.35);
            padding: 4px 10px;
            border-radius: 6px;
            font-size: 13px;
            font-weight: 700;
        }
        /* Active Meeting Layout */
        .meeting-layout {
            display: flex;
            gap: 18px;
            height: calc(100vh - 110px);
        }
        .video-stage {
            flex: 1;
            background: #0d0d0d;
            border: 1px solid #262626;
            border-radius: 12px;
            overflow: hidden;
        }
        .video-stage iframe {
            width: 100%;
            height: 100%;
            border: none;
        }
        .notes-sidebar {
            width: 330px;
            background: #121212;
            border: 1px solid #262626;
            border-radius: 12px;
            display: flex;
            flex-direction: column;
        }
        .notes-list {
            flex: 1;
            overflow-y: auto;
            padding: 14px;
            display: flex;
            flex-direction: column;
            gap: 10px;
        }
        .note-card {
            background: #1c1c1c;
            border: 1px solid #2e2e2e;
            border-radius: 8px;
            padding: 10px 12px;
            font-size: 13px;
        }
        .btn-danger {
            background: #e11d48;
            color: #fff;
            border: none;
            padding: 8px 14px;
            border-radius: 8px;
            font-weight: 600;
            font-size: 13px;
            cursor: pointer;
        }
    </style>
</head>
<body>

    <jsp:include page="nav.jsp" />

    <div class="rooms-wrapper">
        <% if (errorMsg != null) { %>
            <p style="color:#ff3040; margin-bottom:14px;"><%= errorMsg %></p>
        <% } %>

        <%
            try (Connection conn = DBConfig.getConnection()) {

                // Check if user requested an active room code
                if (activeCode != null && !activeCode.trim().isEmpty()) {
                    PreparedStatement rPs = conn.prepareStatement(
                        "SELECT r.*, u.username AS host_name FROM meeting_rooms r " +
                        "JOIN users u ON r.host_id = u.user_id WHERE r.room_code = ? AND r.is_active = TRUE"
                    );
                    rPs.setString(1, activeCode.trim().toUpperCase());
                    ResultSet rRs = rPs.executeQuery();

                    if (rRs.next()) {
                        int roomId = rRs.getInt("room_id");
                        String roomCode = rRs.getString("room_code");
                        String roomTitle = rRs.getString("room_title");
                        String topicTag = rRs.getString("topic_tag");
                        int hostId = rRs.getInt("host_id");
                        String hostName = rRs.getString("host_name");
                        String jitsiRoomName = "InstagramCloneDB_Lecture_" + roomCode.replace("-", "_");
        %>
            <!-- Active Live Room View -->
            <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:14px;">
                <div style="display:flex; align-items:center; gap:12px;">
                    <h2 style="font-size:20px;"><%= roomTitle %></h2>
                    <span class="code-pill"><%= roomCode %></span>
                    <span style="color:#a8a8a8; font-size:13px;">Hosted by @<%= hostName %> • <%= topicTag %></span>
                </div>

                <div style="display:flex; gap:10px;">
                    <a href="rooms.jsp" class="btn-primary" style="background:#363636; width:auto; margin:0; text-decoration:none; padding:8px 14px;">
                        Leave Room
                    </a>
                    <% if (hostId == currentUserId) { %>
                        <form method="post" style="display:inline;">
                            <input type="hidden" name="form_action" value="end_room">
                            <input type="hidden" name="room_id" value="<%= roomId %>">
                            <button type="submit" class="btn-danger">End Meeting for All</button>
                        </form>
                    <% } %>
                </div>
            </div>

            <div class="meeting-layout">
                <!-- Live Video, Audio & Screen Share Frame -->
                <div class="video-stage">
                    <iframe
                        src="https://jit.si<%= jitsiRoomName %>#userInfo.displayName=%22<%= currentUsername %>%22&config.prejoinPageEnabled=false"
                        allow="camera; microphone; fullscreen; display-capture; autoplay">
                    </iframe>
                </div>

                <!-- Persistent Lecture Q&A / Notes Sidebar -->
                <div class="notes-sidebar">
                    <div style="padding:14px 16px; border-bottom:1px solid #262626; font-weight:600; font-size:15px;">
                        <i class="fa-solid fa-chalkboard-user" style="color:#0095f6;"></i> Lecture Q&A & Notes
                    </div>

                    <div class="notes-list" id="notesContainer">
                        <%
                            PreparedStatement nPs = conn.prepareStatement(
                                "SELECT n.note_text, u.username FROM room_notes n JOIN users u ON n.user_id = u.user_id " +
                                "WHERE n.room_id = ? ORDER BY n.created_at ASC"
                            );
                            nPs.setInt(1, roomId);
                            ResultSet nRs = nPs.executeQuery();
                            boolean hasNotes = false;
                            while (nRs.next()) {
                                hasNotes = true;
                        %>
                            <div class="note-card">
                                <div style="color:#0095f6; font-weight:600; font-size:12px; margin-bottom:4px;">@<%= nRs.getString("username") %></div>
                                <div style="line-height:1.4;"><%= nRs.getString("note_text") %></div>
                            </div>
                        <% }
                            if (!hasNotes) { %>
                            <p style="color:#a8a8a8; font-size:13px; text-align:center; margin-top:20px;">
                                Ask questions or post shared lecture links here. Saved permanently in MySQL!
                            </p>
                        <% } %>
                    </div>

                    <form method="post" style="padding:12px; border-top:1px solid #262626; display:flex; gap:8px;">
                        <input type="hidden" name="form_action" value="add_note">
                        <input type="hidden" name="room_id" value="<%= roomId %>">
                        <input type="hidden" name="room_code" value="<%= roomCode %>">
                        <input type="text" name="note_text" class="field" style="margin:0;" placeholder="Ask a question or share note..." required>
                        <button type="submit" class="btn-primary" style="width:auto; margin:0; padding:0 14px;">Post</button>
                    </form>
                </div>
            </div>

        <%
                    } else {
                        out.println("<p style='color:#ff3040; margin-bottom:16px;'>Room code <strong>" + activeCode + "</strong> does not exist or has already ended.</p>");
                    }
                }

                // Show Lobby if not currently inside a valid active room
                if (activeCode == null || activeCode.trim().isEmpty()) {
        %>
            <div style="max-width:960px; margin:0 auto;">
                <h2 style="font-size:22px; margin-bottom:6px;">
                    <i class="fa-solid fa-video" style="color:#0095f6;"></i> Live Lecture & Study Rooms
                </h2>
                <p style="color:#a8a8a8; font-size:14px; margin-bottom:24px;">
                    Host live video classes, screen-share code, or join an active study room with a 6-digit code.
                </p>

                <div class="lobby-grid">
                    <!-- Host a Room -->
                    <div class="panel-card">
                        <h3 style="font-size:16px; margin-bottom:14px;">Host a New Room</h3>
                        <form method="post" style="display:flex; flex-direction:column; gap:10px;">
                            <input type="hidden" name="form_action" value="create_room">
                            <input type="text" name="room_title" class="field" style="margin:0;" placeholder="Room Title (e.g. Java Project Viva Prep)" required>
                            <select name="topic_tag" class="field" style="margin:0;">
                                <option value="Study / Tech">💻 Study / Tech</option>
                                <option value="Creative">🎨 Creative Workshop</option>
                                <option value="Chill">☕ Community Hangout</option>
                            </select>
                            <button type="submit" class="btn-primary">Start Instant Meeting</button>
                        </form>
                    </div>

                    <!-- Join by Code -->
                    <div class="panel-card">
                        <h3 style="font-size:16px; margin-bottom:14px;">Join with Room Code</h3>
                        <form method="get" style="display:flex; flex-direction:column; gap:10px;">
                            <input type="text" name="code" class="field" style="margin:0; text-transform:uppercase;" placeholder="Enter Code (e.g. INSTA-4821)" required>
                            <button type="submit" class="btn-primary" style="background:#363636;">Join Room</button>
                        </form>
                    </div>
                </div>

                <!-- Live Active Rooms List -->
                <h3 style="font-size:16px; color:#a8a8a8; margin-bottom:14px;">Live Rooms Happening Now</h3>
                <%
                    Statement st = conn.createStatement();
                    ResultSet liveRs = st.executeQuery(
                        "SELECT r.*, u.username AS host_name FROM meeting_rooms r " +
                        "JOIN users u ON r.host_id = u.user_id WHERE r.is_active = TRUE ORDER BY r.created_at DESC"
                    );
                    boolean anyLive = false;
                    while (liveRs.next()) {
                        anyLive = true;
                        String rCode = liveRs.getString("room_code");
                %>
                    <div class="room-item">
                        <div>
                            <div style="display:flex; align-items:center; gap:10px; margin-bottom:4px;">
                                <strong style="font-size:16px;"><%= liveRs.getString("room_title") %></strong>
                                <span class="code-pill"><%= rCode %></span>
                            </div>
                            <div style="color:#a8a8a8; font-size:13px;">
                                Hosted by <strong>@<%= liveRs.getString("host_name") %></strong> • <%= liveRs.getString("topic_tag") %>
                            </div>
                        </div>
                        <a href="rooms.jsp?code=<%= rCode %>" class="btn-primary" style="width:auto; margin:0; text-decoration:none; padding:9px 18px;">
                            Join Live
                        </a>
                    </div>
                <% }
                    if (!anyLive) { %>
                    <div class="panel-card" style="text-align:center; color:#a8a8a8; padding:34px;">
                        No live rooms running right now. Click <strong>Start Instant Meeting</strong> above to host one!
                    </div>
                <% } %>
            </div>
        <%
                }
            } catch (Exception e) {
                out.println("<p style='color:red;'>Database Error: " + e.getMessage() + "</p>");
            }
        %>
    </div>

    <script>
        const notesBox = document.getElementById('notesContainer');
        if (notesBox) notesBox.scrollTop = notesBox.scrollHeight;
    </script>

</body>
</html>
