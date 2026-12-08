# Kế Hoạch Nâng Cấp SmartKho (Tuần tới)

## 1. Chuyển Database từ Google Sheets sang Realtime DB (Supabase / Firebase)
- **Mục tiêu**: Tốc độ phản hồi nhanh (~0,2 – 0,5s thay vì 2–3s) và **Live (Realtime)** tự động cập nhật số liệu trên tất cả điện thoại đang mở app.
- **Triển khai**: Giữ nguyên kiến trúc file tĩnh (`index.html` + `app.js`) dùng CDN, không cần React/Node.js, vẫn deploy qua GitHub → Vercel.
- **An toàn đồng thời**: Dùng transaction của DB để đảm bảo không bao giờ xuất lố khi nhiều người thao tác cùng lúc.

## 2. Nâng cấp Tab Lịch sử giao dịch (`#tab-history`)
- **Phân trang (Pagination)**: Chia nhỏ danh sách lịch sử theo trang (ví dụ 20–50 dòng/trang) để tải nhanh và gọn gàng trên điện thoại, đồng thời tiết kiệm lượt đọc dữ liệu.
- **Tìm kiếm (Search)**: Tìm nhanh lịch sử theo Mã giao dịch, Mã WO, Mã/Tên vật tư (Thùng / Spool / Pallet), Người thực hiện, Loại giao dịch (Nhập/Xuất) và Ghi chú.
