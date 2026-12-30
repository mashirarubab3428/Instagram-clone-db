<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    if (session.getAttribute("user_id") == null) {
        response.sendRedirect("login.jsp");
        return;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Create • Instagram</title>
    <link rel="stylesheet" href="app.css">
    <link rel="stylesheet" href="https://cloudflare.com">
    <style>
        .upload-card {
            background: #262626;
            width: 100%;
            max-width: 480px;
            border-radius: 12px;
            overflow: hidden;
            margin-top: 18px;
        }
        .upload-top {
            display: flex;
            justify-content: space-between;
            align-items: center;
            padding: 12px 16px;
            border-bottom: 1px solid #363636;
            font-weight: 600;
        }
        .preview-area {
            width: 100%;
            height: 230px;
            background: #121212;
            border: 1px dashed #444;
            border-radius: 8px;
            display: flex;
            flex-direction: column;
            justify-content: center;
            align-items: center;
            overflow: hidden;
        }
        .preview-area img, .preview-area video {
            width: 100%;
            height: 100%;
            object-fit: cover;
            display: none;
        }
        .special-box {
            background: #181818;
            border: 1px solid #363636;
            padding: 10px 12px;
            border-radius: 8px;
        }
    </style>
</head>
<body>

    <jsp:include page="nav.jsp" />

    <div class="page-shell">
        <form action="MediaUploadServlet" method="post" enctype="multipart/form-data" class="upload-card">
            <input type="hidden" name="upload_mode" value="post">
            <div class="upload-top">
                <a href="feed.jsp" style="color:#fff;"><i class="fa-solid fa-arrow-left"></i></a>
                <span>Create new post</span>
                <button type="submit" class="mini-btn" style="font-size:15px;">Share</button>
            </div>

            <div style="padding:16px; display:flex; flex-direction:column; gap:10px;">
                <div class="preview-area">
                    <i id="phIcon" class="fa-regular fa-images" style="font-size:40px; color:#a8a8a8; margin-bottom:8px;"></i>
                    <span id="phText" style="color:#a8a8a8; font-size:14px;">Select a photo or .mp4 video</span>
                    <img id="imgPrev" alt="Preview">
                    <video id="vidPrev" controls muted loop></video>
                </div>

                <label for="media_file" class="btn-primary" style="text-align:center; width:auto; align-self:center; padding:8px 18px;">
                    Select from computer
                </label>
                <input type="file" id="media_file" name="media_file" accept="image/*,video/mp4,video/webm" required style="display:none;" onchange="showPreview(event)">

                <div style="display:flex; gap:10px;">
                    <select name="post_type" class="field" style="margin:0;">
                        <option value="photo">Photo Post</option>
                        <option value="reel">Reel (Video)</option>
                    </select>

                    <select name="mood_tag" class="field" style="margin:0;">
                        <option value="Study / Tech">💻 Study / Tech</option>
                        <option value="Travel">✈️ Travel</option>
                        <option value="Creative">🎨 Creative</option>
                        <option value="Chill">☕ Chill</option>
                    </select>
                </div>

                <!-- Feature #2 & #3 Row -->
                <div style="display:flex; gap:10px;">
                    <div class="special-box" style="flex:1;">
                        <label style="display:block; font-size:11px; color:#38bdf8; font-weight:600; margin-bottom:4px;">
                            <i class="fa-solid fa-hourglass-half"></i> Time-Capsule Unlock
                        </label>
                        <input type="datetime-local" name="unlock_at" class="field" style="margin:0; font-size:12px; color-scheme: dark;">
                    </div>

                    <div class="special-box" style="flex:1;">
                        <label style="display:block; font-size:11px; color:#f43f5e; font-weight:600; margin-bottom:4px;">
                            <i class="fa-solid fa-fire"></i> Self-Destruct (Max Views)
                        </label>
                        <input type="number" name="max_views" min="1" max="1000" placeholder="e.g. 3 (Optional)" class="field" style="margin:0; font-size:12px;">
                    </div>
                </div>

                <textarea name="caption" rows="2" class="field" placeholder="Write a caption..."></textarea>
            </div>
        </form>
    </div>

    <script>
        function showPreview(e) {
            const file = e.target.files[0];
            if (!file) return;
            document.getElementById('phIcon').style.display = 'none';
            document.getElementById('phText').style.display = 'none';
            const img = document.getElementById('imgPrev');
            const vid = document.getElementById('vidPrev');
            const url = URL.createObjectURL(file);

            if (file.type.startsWith('video/')) {
                img.style.display = 'none';
                vid.src = url;
                vid.style.display = 'block';
            } else {
                vid.style.display = 'none';
                img.src = url;
                img.style.display = 'block';
            }
        }
    </script>

</body>
</html>
