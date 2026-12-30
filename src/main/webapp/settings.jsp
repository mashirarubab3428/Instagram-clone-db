<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, org.example.DBConfig" %>
<%
    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }
    int currentUserId = (int) session.getAttribute("user_id");
    String tab = request.getParameter("tab");
    if (tab == null || tab.trim().isEmpty()) tab = "profile";

    String successMsg = null;
    String errorMsg = null;

    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String action = request.getParameter("settings_action");

        try (Connection conn = DBConfig.getConnection()) {
            if ("update_account".equals(action)) {
                String fullName = request.getParameter("full_name");
                String username = request.getParameter("username");
                String email = request.getParameter("email");
                String bio = request.getParameter("bio");
                String skills = request.getParameter("skills");

                PreparedStatement ps = conn.prepareStatement(
                    "UPDATE users SET full_name=?, username=?, email=?, bio=?, skills=? WHERE user_id=?"
                );
                ps.setString(1, fullName.trim());
                ps.setString(2, username.trim());
                ps.setString(3, email.trim());
                ps.setString(4, bio);
                ps.setString(5, skills);
                ps.setInt(6, currentUserId);
                ps.executeUpdate();

                session.setAttribute("username", username.trim());
                successMsg = "Profile details updated successfully!";
                tab = "profile";

            } else if ("change_password".equals(action)) {
                String oldPass = request.getParameter("old_password");
                String newPass = request.getParameter("new_password");
                String confirmPass = request.getParameter("confirm_password");

                if (!newPass.equals(confirmPass)) {
                    errorMsg = "New passwords do not match.";
                } else {
                    PreparedStatement chk = conn.prepareStatement("SELECT password FROM users WHERE user_id=?");
                    chk.setInt(1, currentUserId);
                    ResultSet rs = chk.executeQuery();
                    if (rs.next() && rs.getString("password").equals(oldPass)) {
                        PreparedStatement upd = conn.prepareStatement("UPDATE users SET password=? WHERE user_id=?");
                        upd.setString(1, newPass);
                        upd.setInt(2, currentUserId);
                        upd.executeUpdate();
                        successMsg = "Password changed successfully!";
                    } else {
                        errorMsg = "Current password is incorrect.";
                    }
                }
                tab = "security";

            } else if ("update_privacy".equals(action)) {
                boolean isPrivate = request.getParameter("is_private") != null;
                boolean showActivity = request.getParameter("show_activity") != null;

                PreparedStatement ps = conn.prepareStatement(
                    "UPDATE users SET is_private=?, show_activity=? WHERE user_id=?"
                );
                ps.setBoolean(1, isPrivate);
                ps.setBoolean(2, showActivity);
                ps.setInt(3, currentUserId);
                ps.executeUpdate();
                successMsg = "Privacy & activity preferences saved!";
                tab = "privacy";

            } else if ("unblock_user".equals(action)) {
                int blockedId = Integer.parseInt(request.getParameter("blocked_id"));
                PreparedStatement ps = conn.prepareStatement(
                    "DELETE FROM blocked_users WHERE blocker_id=? AND blocked_id=?"
                );
                ps.setInt(1, currentUserId);
                ps.setInt(2, blockedId);
                ps.executeUpdate();
                successMsg = "User unblocked.";
                tab = "blocked";

            } else if ("deactivate_account".equals(action)) {
                PreparedStatement ps = conn.prepareStatement("UPDATE users SET is_active = FALSE WHERE user_id=?");
                ps.setInt(1, currentUserId);
                ps.executeUpdate();
                session.invalidate();
                response.sendRedirect("login.jsp?status=deactivated");
                return;

            } else if ("delete_account".equals(action)) {
                String confirmPass = request.getParameter("delete_password");
                PreparedStatement chk = conn.prepareStatement("SELECT password FROM users WHERE user_id=?");
                chk.setInt(1, currentUserId);
                ResultSet rs = chk.executeQuery();

                if (rs.next() && rs.getString("password").equals(confirmPass)) {
                    PreparedStatement del = conn.prepareStatement("DELETE FROM users WHERE user_id=?");
                    del.setInt(1, currentUserId);
                    del.executeUpdate();
                    session.invalidate();
                    response.sendRedirect("login.jsp?status=deleted");
                    return;
                } else {
                    errorMsg = "Incorrect password. Account deletion cancelled.";
                    tab = "ownership";
                }
            }
        } catch (Exception e) {
            errorMsg = "Error: " + e.getMessage();
        }
    }

    String fullName = "", username = "", email = "", bio = "", skills = "";
    boolean isPrivate = false, showActivity = true;
    List<Map<String, String>> blockedList = new ArrayList<>();

    try (Connection conn = DBConfig.getConnection()) {
        PreparedStatement ps = conn.prepareStatement("SELECT * FROM users WHERE user_id=?");
        ps.setInt(1, currentUserId);
        ResultSet rs = ps.executeQuery();
        if (rs.next()) {
            fullName = rs.getString("full_name");
            username = rs.getString("username");
            email = rs.getString("email");
            bio = rs.getString("bio") != null ? rs.getString("bio") : "";
            skills = rs.getString("skills") != null ? rs.getString("skills") : "";
            isPrivate = rs.getBoolean("is_private");
            showActivity = rs.getBoolean("show_activity");
        }

        PreparedStatement bPs = conn.prepareStatement(
            "SELECT u.user_id, u.username, u.full_name FROM blocked_users b JOIN users u ON b.blocked_id = u.user_id WHERE b.blocker_id = ?"
        );
        bPs.setInt(1, currentUserId);
        ResultSet bRs = bPs.executeQuery();
        while (bRs.next()) {
            Map<String, String> m = new HashMap<>();
            m.put("id", bRs.getString("user_id"));
            m.put("username", bRs.getString("username"));
            m.put("full_name", bRs.getString("full_name"));
            blockedList.add(m);
        }
    } catch (Exception e) {
        errorMsg = "Load Error: " + e.getMessage();
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Settings • Instagram</title>
    <link rel="stylesheet" href="app.css">
    <style>
        .settings-container {
            margin-left: 244px;
            width: calc(100% - 244px);
            min-height: 100vh;
            display: flex;
            justify-content: center;
            padding: 32px 24px;
        }
        .settings-box {
            width: 100%;
            max-width: 920px;
            background: #121212;
            border: 1px solid #262626;
            border-radius: 14px;
            display: flex;
            min-height: 580px;
            overflow: hidden;
        }
        .settings-menu {
            width: 265px;
            border-right: 1px solid #262626;
            padding: 20px 12px;
            display: flex;
            flex-direction: column;
            gap: 4px;
        }
        .menu-heading {
            font-size: 12px;
            font-weight: 700;
            color: #a8a8a8;
            text-transform: uppercase;
            padding: 14px 12px 6px;
            letter-spacing: 0.5px;
        }
        .tab-link {
            display: flex;
            align-items: center;
            gap: 10px;
            padding: 11px 14px;
            border-radius: 8px;
            color: #f5f5f5;
            text-decoration: none;
            font-size: 14px;
            transition: background 0.15s;
        }
        .tab-link:hover { background: #1e1e1e; }
        .tab-link.active { background: #262626; font-weight: 600; color: #0095f6; }
        .settings-content {
            flex: 1;
            padding: 30px 36px;
        }
        .form-group { margin-bottom: 16px; }
        .form-group label { display: block; font-size: 13px; color: #a8a8a8; margin-bottom: 6px; font-weight: 600; }
        .pass-wrap {
            position: relative;
            display: flex;
            align-items: center;
        }
        .pass-wrap .field {
            padding-right: 42px;
            margin-bottom: 0;
        }
        .eye-btn {
            position: absolute;
            right: 12px;
            background: none;
            border: none;
            color: #a8a8a8;
            cursor: pointer;
            padding: 4px;
            display: flex;
            align-items: center;
        }
        .eye-btn:hover { color: #ffffff; }
        .toggle-row {
            display: flex;
            justify-content: space-between;
            align-items: center;
            padding: 14px 16px;
            background: #1a1a1a;
            border: 1px solid #2e2e2e;
            border-radius: 10px;
            margin-bottom: 12px;
        }
        .danger-zone {
            border: 1px solid #881337;
            background: rgba(136, 19, 55, 0.12);
            border-radius: 12px;
            padding: 18px;
            margin-top: 20px;
        }
        .btn-danger {
            background: #e11d48;
            color: #fff;
            border: none;
            padding: 10px 18px;
            border-radius: 8px;
            font-weight: 600;
            font-size: 14px;
            cursor: pointer;
        }
        .btn-warn {
            background: #d97706;
            color: #fff;
            border: none;
            padding: 10px 18px;
            border-radius: 8px;
            font-weight: 600;
            font-size: 14px;
            cursor: pointer;
        }
    </style>
</head>
<body>

    <jsp:include page="nav.jsp" />

    <div class="settings-container">
        <div class="settings-box">
            <!-- Left Settings Navigation -->
            <div class="settings-menu">
                <div style="padding: 6px 12px 12px; font-size: 20px; font-weight: 700;">Settings</div>

                <div class="menu-heading">Accounts Center</div>
                <a href="settings.jsp?tab=profile" class="tab-link <%= "profile".equals(tab) ? "active" : "" %>">
                    <span>👤 Edit Profile &amp; Info</span>
                </a>
                <a href="settings.jsp?tab=security" class="tab-link <%= "security".equals(tab) ? "active" : "" %>">
                    <span>🛡️ Password &amp; Security</span>
                </a>

                <div class="menu-heading">How others see you</div>
                <a href="settings.jsp?tab=privacy" class="tab-link <%= "privacy".equals(tab) ? "active" : "" %>">
                    <span>🔒 Account Privacy &amp; Activity</span>
                </a>
                <a href="settings.jsp?tab=blocked" class="tab-link <%= "blocked".equals(tab) ? "active" : "" %>">
                    <span>🚫 Blocked Accounts</span>
                </a>

                <div class="menu-heading">Account Control</div>
                <a href="settings.jsp?tab=ownership" class="tab-link <%= "ownership".equals(tab) ? "active" : "" %>" style="color:#fb7185;">
                    <span>⚠️ Deactivate or Delete</span>
                </a>
            </div>

            <!-- Right Settings Content -->
            <div class="settings-content">
                <% if (successMsg != null) { %>
                    <div style="background:rgba(16,185,129,0.15); border:1px solid #10b981; color:#34d399; padding:10px 14px; border-radius:8px; margin-bottom:18px; font-size:13px;">
                        <%= successMsg %>
                    </div>
                <% } %>
                <% if (errorMsg != null) { %>
                    <div style="background:rgba(244,63,94,0.15); border:1px solid #f43f5e; color:#fb7185; padding:10px 14px; border-radius:8px; margin-bottom:18px; font-size:13px;">
                        <%= errorMsg %>
                    </div>
                <% } %>

                <% if ("profile".equals(tab)) { %>
                    <h2 style="margin-bottom:6px;">Edit Profile &amp; Personal Details</h2>
                    <p style="color:#a8a8a8; font-size:13px; margin-bottom:22px;">Update your public profile identity, email, bio, and endorsement skills.</p>

                    <form method="post">
                        <input type="hidden" name="settings_action" value="update_account">
                        <div class="form-group">
                            <label>Full Name</label>
                            <input type="text" name="full_name" class="field" value="<%= fullName %>" required>
                        </div>
                        <div class="form-group">
                            <label>Username</label>
                            <input type="text" name="username" class="field" value="<%= username %>" required>
                        </div>
                        <div class="form-group">
                            <label>Email Address</label>
                            <input type="email" name="email" class="field" value="<%= email %>" required>
                        </div>
                        <div class="form-group">
                            <label>Bio</label>
                            <textarea name="bio" rows="3" class="field"><%= bio %></textarea>
                        </div>
                        <div class="form-group">
                            <label>Endorsement Skills (comma-separated)</label>
                            <input type="text" name="skills" class="field" value="<%= skills %>">
                        </div>
                        <button type="submit" class="btn-primary" style="width:auto; padding:10px 24px;">Save Profile Settings</button>
                    </form>

                <% } else if ("security".equals(tab)) { %>
                    <h2 style="margin-bottom:6px;">Password &amp; Security</h2>
                    <p style="color:#a8a8a8; font-size:13px; margin-bottom:22px;">Change your account password to keep your profile secure.</p>

                    <form method="post">
                        <input type="hidden" name="settings_action" value="change_password">
                        <div class="form-group">
                            <label>Current Password</label>
                            <div class="pass-wrap">
                                <input type="password" id="oldPass" name="old_password" class="field" placeholder="Enter current password" required>
                                <button type="button" class="eye-btn" onclick="togglePass('oldPass', this)" title="Show / Hide Password">
                                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>
                                </button>
                            </div>
                        </div>
                        <div class="form-group">
                            <label>New Password</label>
                            <div class="pass-wrap">
                                <input type="password" id="newPass" name="new_password" class="field" placeholder="Enter new password" required>
                                <button type="button" class="eye-btn" onclick="togglePass('newPass', this)" title="Show / Hide Password">
                                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>
                                </button>
                            </div>
                        </div>
                        <div class="form-group">
                            <label>Confirm New Password</label>
                            <div class="pass-wrap">
                                <input type="password" id="confirmPass" name="confirm_password" class="field" placeholder="Re-enter new password" required>
                                <button type="button" class="eye-btn" onclick="togglePass('confirmPass', this)" title="Show / Hide Password">
                                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>
                                </button>
                            </div>
                        </div>
                        <button type="submit" class="btn-primary" style="width:auto; padding:10px 24px; margin-top:6px;">Change Password</button>
                    </form>

                <% } else if ("privacy".equals(tab)) { %>
                    <h2 style="margin-bottom:6px;">Account Privacy &amp; Activity Status</h2>
                    <p style="color:#a8a8a8; font-size:13px; margin-bottom:22px;">Control who can see your content and online status.</p>

                    <form method="post">
                        <input type="hidden" name="settings_action" value="update_privacy">
                        <div class="toggle-row">
                            <div>
                                <div style="font-weight:600; font-size:15px;">Private Account</div>
                                <div style="color:#a8a8a8; font-size:12px;">When your account is private, only approved followers can view your full posts.</div>
                            </div>
                            <input type="checkbox" name="is_private" <%= isPrivate ? "checked" : "" %> style="width:20px; height:20px; accent-color:#0095f6;">
                        </div>

                        <div class="toggle-row">
                            <div>
                                <div style="font-weight:600; font-size:15px;">Show Activity Status</div>
                                <div style="color:#a8a8a8; font-size:12px;">Allow accounts you follow and anyone you message to see when you were last active.</div>
                            </div>
                            <input type="checkbox" name="show_activity" <%= showActivity ? "checked" : "" %> style="width:20px; height:20px; accent-color:#0095f6;">
                        </div>

                        <button type="submit" class="btn-primary" style="width:auto; padding:10px 24px; margin-top:8px;">Save Privacy Settings</button>
                    </form>

                <% } else if ("blocked".equals(tab)) { %>
                    <h2 style="margin-bottom:6px;">Blocked Accounts</h2>
                    <p style="color:#a8a8a8; font-size:13px; margin-bottom:22px;">People you block cannot message you or find your profile.</p>

                    <% if (blockedList.isEmpty()) { %>
                        <div style="background:#1a1a1a; border:1px solid #262626; border-radius:10px; padding:28px; text-align:center; color:#a8a8a8;">
                            You haven't blocked anyone yet.
                        </div>
                    <% } else {
                        for (Map<String, String> b : blockedList) { %>
                        <div class="toggle-row">
                            <div>
                                <strong>@<%= b.get("username") %></strong>
                                <div style="color:#a8a8a8; font-size:12px;"><%= b.get("full_name") %></div>
                            </div>
                            <form method="post">
                                <input type="hidden" name="settings_action" value="unblock_user">
                                <input type="hidden" name="blocked_id" value="<%= b.get("id") %>">
                                <button type="submit" class="btn-primary" style="width:auto; padding:6px 14px; background:#363636;">Unblock</button>
                            </form>
                        </div>
                    <%  }
                    } %>

                <% } else if ("ownership".equals(tab)) { %>
                    <h2 style="margin-bottom:6px;">Deactivation or Deletion</h2>
                    <p style="color:#a8a8a8; font-size:13px; margin-bottom:20px;">Manage temporary deactivation or permanent removal of your Instagram account.</p>

                    <div style="background:#1a1a1a; border:1px solid #363636; border-radius:12px; padding:18px;">
                        <h3 style="font-size:16px; color:#fbbf24; margin-bottom:6px;">Temporarily Deactivate Account</h3>
                        <p style="color:#a8a8a8; font-size:13px; line-height:1.5; margin-bottom:14px;">
                            Your profile, photos, comments, and likes will be hidden until you reactivate your account by logging back in.
                        </p>
                        <form method="post" onsubmit="return confirm('Temporarily deactivate your account? You can reactivate anytime by logging back in.');">
                            <input type="hidden" name="settings_action" value="deactivate_account">
                            <button type="submit" class="btn-warn">Temporarily Deactivate Account</button>
                        </form>
                    </div>

                    <div class="danger-zone">
                        <h3 style="font-size:16px; color:#fb7185; margin-bottom:6px;">Permanently Delete Account</h3>
                        <p style="color:#fecdd3; font-size:13px; line-height:1.5; margin-bottom:14px;">
                            Warning: This action is permanent and cannot be undone. Your profile, posts, Reels, messages, and followers will be wiped from MySQL permanently.
                        </p>
                        <form method="post" onsubmit="return confirm('FINAL WARNING: Permanently delete your account and all data?');">
                            <input type="hidden" name="settings_action" value="delete_account">
                            <div class="pass-wrap" style="margin-bottom:10px;">
                                <input type="password" id="delPass" name="delete_password" class="field" placeholder="Enter your password to confirm permanent deletion" required>
                                <button type="button" class="eye-btn" onclick="togglePass('delPass', this)" title="Show / Hide Password">
                                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>
                                </button>
                            </div>
                            <button type="submit" class="btn-danger">Permanently Delete My Account</button>
                        </form>
                    </div>
                <% } %>
            </div>
        </div>
    </div>

    <script>
        const eyeOpenSvg = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>';
        const eyeOffSvg = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24"/><line x1="1" y1="1" x2="23" y2="23"/></svg>';

        function togglePass(inputId, btn) {
            const input = document.getElementById(inputId);
            if (input.type === 'password') {
                input.type = 'text';
                btn.innerHTML = eyeOffSvg;
            } else {
                input.type = 'password';
                btn.innerHTML = eyeOpenSvg;
            }
        }
    </script>

</body>
</html>
