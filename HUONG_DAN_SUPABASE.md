# Hướng Dẫn Chuyển Từ Google Sheets Sang Supabase Free (Live Realtime ~0.2s)

Chỉ mất khoảng **5 phút** để khởi tạo database và chuyển toàn bộ dữ liệu hiện tại sang Supabase mà **không cần cài đặt phần mềm gì trên máy tính**.

---

## Bước 1: Tạo Project miễn phí trên Supabase
1. Truy cập https://supabase.com → bấm **Start your project** và đăng nhập (bằng GitHub hoặc Google).
2. Bấm **New project**:
   - **Name**: `SmartKho`
   - **Database Password**: Tự đặt một mật khẩu bất kỳ và lưu lại.
   - **Region**: Chọn **Southeast Asia (Singapore)** (`ap-southeast-1`) để tốc độ về Việt Nam nhanh nhất (~40–80ms).
   - **Plan**: Chọn **Free ($0/month)**.
3. Bấm **Create new project** và đợi khoảng 1 phút để hệ thống khởi tạo xong.

---

## Bước 2: Chạy file SQL tạo bảng & bật Live Realtime
1. Ở thanh menu bên trái của Supabase, chọn **SQL Editor** → bấm **+ New query**.
2. Mở file `supabase-setup.sql` trong thư mục dự án trên máy tính, **copy toàn bộ nội dung** và dán vào ô SQL Editor.
3. Bấm nút **Run** (hoặc `Ctrl + Enter`).
4. Khi góc dưới báo **`Success. No rows returned`** là toàn bộ 4 bảng (`nguoi_dung`, `san_pham`, `work_order`, `lich_su`), cơ chế khóa chống xuất lố (`FOR UPDATE`) và kênh **Realtime Live** đã sẵn sàng!

---

## Bước 3: Lấy Project URL & Anon Public Key
1. Ở menu bên trái Supabase, chọn **Project Settings** (biểu tượng bánh răng dưới cùng).
2. Copy 2 thông tin sau:
   - **Project URL**: nằm trong mục **Data API** (có dạng `https://xxxxxxxxxxxx.supabase.co`).
   - **Anon / Publishable Key**: nằm trong mục **API Keys** (chọn key `anon` / `publishable` công khai — **không** dùng `service_role` / `secret` key).

---

## Bước 4: Chuyển toàn bộ dữ liệu từ Google Sheet sang Supabase (1 chạm)
1. Upload 2 file mới `index.html` và `app.js` lên GitHub để Vercel cập nhật giao diện mới (lúc này app vẫn tự kết nối Google Sheet cũ bình thường).
2. Mở web app SmartKho, đăng nhập bằng tài khoản **Admin** → bấm **Cấu hình kết nối** (biểu tượng bánh răng).
3. Dán **Project URL** và **Anon / Publishable Public Key** vào khung màu xanh **Supabase Realtime DB**.
4. Bấm nút màu cam **"Chuyển dữ liệu từ Google Sheet sang Supabase (1 chạm)"** → xác nhận.
   - Hệ thống sẽ tự động copy toàn bộ **Vật tư, Work Order, Lịch sử giao dịch và Tài khoản** từ Google Sheet sang Supabase trong vài giây!
   - *Lưu ý*: Các tài khoản nhân sự chuyển sang sẽ có mật khẩu khởi tạo là `123456` (nhân sự có thể đổi mật khẩu ngay trên app sau khi đăng nhập).

---

## Bước 5: Lưu cố định cho TẤT CẢ điện thoại mới tự động kết nối
Sau khi kiểm tra dữ liệu trên Supabase đã chuẩn:
1. Mở file `app.js` trên máy tính, ngay ở dòng 14–15 đầu file (`DEFAULT_CONFIG`):
   ```js
   const DEFAULT_CONFIG = {
     supabaseUrl: "https://xxxxxxxxxxxx.supabase.co",
     supabaseAnonKey: "DÁN_KEY_CỦA_BẠN_VÀO_ĐÂY",
     ...
   ```
2. Lưu file `app.js` và upload lên GitHub một lần nữa.
3. Từ lúc này, **mọi điện thoại và máy tính mới** chỉ cần mở link web Vercel là tự động chạy trên **⚡ Supabase Realtime Live (~0.2s)**, người này vừa bấm xuất là màn hình máy người kia tự nhảy số tức thì!
