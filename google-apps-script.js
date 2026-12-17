/**
 * ====================================================================
 * GOOGLE APPS SCRIPT - API QUẢN LÝ THÙNG, PALLET & SPOOL QUẤN CÁP
 * (HỆ THỐNG PHÂN CẤP TẠO TÀI KHOẢN: ADMIN TẠO QL+NV, QL TẠO NV)
 * ====================================================================
 */

function setupDatabase() {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  
  // Sheet 1: SanPham
  var sheetSP = ss.getSheetByName("SanPham");
  if (!sheetSP) {
    sheetSP = ss.insertSheet("SanPham");
    sheetSP.appendRow(["MaSP", "TenSP", "DanhMuc", "DonViTinh", "SoLuongTon", "TonToiThieu", "HinhAnh", "GhiChu"]);
    sheetSP.getRange(1, 1, 1, 8).setFontWeight("bold").setBackground("#3b82f6").setFontColor("#ffffff");
    
    sheetSP.appendRow(["BOX-305M", "Thùng carton đóng cáp 305m", "Thùng (Box)", "Thùng", 250, 50, "https://images.unsplash.com/photo-1589939705384-5185137a7f0f?w=300", "In logo công ty, loại 5 lớp"]);
    sheetSP.appendRow(["BOX-PLASTIC", "Thùng nhựa rỗng chứa phụ kiện cáp", "Thùng (Box)", "Cái", 120, 20, "https://images.unsplash.com/photo-1530587191325-3db32d826c18?w=300", "Thùng nhựa đặc màu xanh"]);
    sheetSP.appendRow(["PAL-WO-1111", "Pallet gỗ 1100x1100mm", "Pallet", "Cái", 85, 15, "https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=300", "Pallet 2 hướng nâng đã khử trùng ISPM 15"]);
    sheetSP.appendRow(["PAL-PL-1210", "Pallet nhựa 1200x1000mm tải nặng", "Pallet", "Cái", 40, 10, "https://images.unsplash.com/photo-1587293852726-70cdb56c2866?w=300", "Chống tĩnh điện, dùng trong kho sạch"]);
    sheetSP.appendRow(["SPL-WOOD-800", "Spool gỗ Ø800mm quấn cáp điện lực", "Spool quấn cáp", "Cuộn", 60, 15, "https://images.unsplash.com/photo-1590735213920-68192a487dc2?w=300", "Spool gỗ nguyên khối chịu lực"]);
    sheetSP.appendRow(["SPL-PLAS-400", "Spool nhựa Ø400mm quấn cáp viễn thông", "Spool quấn cáp", "Cuộn", 150, 30, "https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=300", "Spool nhựa ABS tái sử dụng"]);
    sheetSP.appendRow(["SPL-STEEL-1200", "Spool thép Ø1200mm quấn cáp ngầm tải nặng", "Spool quấn cáp", "Cuộn", 25, 5, "https://images.unsplash.com/photo-1504917599217-d4dc5ebe6122?w=300", "Rulo thép mạ kẽm"]);
  }
  
  // Sheet 2: LichSu
  var sheetLS = ss.getSheetByName("LichSu");
  if (!sheetLS) {
    sheetLS = ss.insertSheet("LichSu");
    sheetLS.appendRow(["MaGiaoDich", "NgayGio", "LoaiGiaoDich", "MaSP", "TenSP", "SoLuong", "MaWO", "NguoiThucHien", "HinhAnh", "GhiChu"]);
    sheetLS.getRange(1, 1, 1, 10).setFontWeight("bold").setBackground("#10b981").setFontColor("#ffffff");
  }

  // Sheet 3: NguoiDung
  var sheetND = ss.getSheetByName("NguoiDung");
  if (!sheetND) {
    sheetND = ss.insertSheet("NguoiDung");
    sheetND.appendRow(["TenDangNhap", "MatKhau", "HoTen", "VaiTro", "TrangThai", "GhiChu"]);
    sheetND.getRange(1, 1, 1, 6).setFontWeight("bold").setBackground("#6366f1").setFontColor("#ffffff");
    
    sheetND.appendRow(["admin", "123456", "Quản Lý Kho", "ADMIN", "HoatDong", "Toàn quyền quản trị"]);
    sheetND.appendRow(["thukho", "123456", "Thủ Kho Vật Tư", "THU_KHO", "HoatDong", "Quản lý tồn Thùng/Pallet/Spool"]);
    sheetND.appendRow(["nhanvien", "123456", "Nhân Viên Cấp Phát", "NHAN_VIEN", "HoatDong", "Xuất/Nhập Thùng/Pallet/Spool"]);
  }

  // Sheet 4: WorkOrder
  var sheetWO = ss.getSheetByName("WorkOrder");
  if (!sheetWO) {
    sheetWO = ss.insertSheet("WorkOrder");
    sheetWO.appendRow(["MaWO", "MaSP", "TenSP", "SoLuongYeuCau", "SoLuongDaPhat", "TrangThai", "NgayTao", "GhiChu"]);
    sheetWO.getRange(1, 1, 1, 8).setFontWeight("bold").setBackground("#f59e0b").setFontColor("#ffffff");
    
    sheetWO.appendRow(["WO-CABLE-001", "SPL-WOOD-800", "Spool gỗ Ø800mm quấn cáp điện lực", 30, 10, "Đang cấp phát", new Date(), "Cấp cho Chuyền bọc vỏ cáp số 1"]);
    sheetWO.appendRow(["WO-CABLE-001", "BOX-305M", "Thùng carton đóng cáp 305m (5 lớp)", 50, 20, "Đang cấp phát", new Date(), "Cấp cho Chuyền bọc vỏ cáp số 1"]);
    sheetWO.appendRow(["WO-CABLE-001", "PAL-WO-1111", "Pallet gỗ 1100x1100mm đóng hàng", 10, 0, "Chưa cấp phát", new Date(), "Cấp cho Chuyền bọc vỏ cáp số 1"]);
    sheetWO.appendRow(["WO-CABLE-002", "BOX-305M", "Thùng carton đóng cáp 305m", 100, 100, "Đã đủ", new Date(), "Cấp đóng gói đơn hàng dự án (ĐÃ ĐỦ 100/100)"]);
    sheetWO.appendRow(["WO-CABLE-003", "PAL-WO-1111", "Pallet gỗ 1100x1100mm", 20, 0, "Chưa cấp phát", new Date(), "Cấp cho tổ đóng pallet xuất cảng"]);
  }
}

// Xử lý GET
function doGet(e) {
  var lock = LockService.getScriptLock();
  lock.tryLock(10000);
  
  try {
    var ss = SpreadsheetApp.getActiveSpreadsheet();
    var action = e.parameter.action || "get_all";
    var userRole = (e.parameter.role || "").toUpperCase();
    
    var sheetSP = ss.getSheetByName("SanPham");
    var sheetLS = ss.getSheetByName("LichSu");
    var sheetND = ss.getSheetByName("NguoiDung");
    var sheetWO = ss.getSheetByName("WorkOrder");
    
    if (!sheetSP || !sheetLS || !sheetND || !sheetWO) {
      setupDatabase();
      sheetSP = ss.getSheetByName("SanPham");
      sheetLS = ss.getSheetByName("LichSu");
      sheetND = ss.getSheetByName("NguoiDung");
      sheetWO = ss.getSheetByName("WorkOrder");
    }
    
    if (action === "get_all") {
      var spData = sheetSP.getDataRange().getValues();
      var lsData = sheetLS ? sheetLS.getDataRange().getValues() : [];
      var woData = sheetWO ? sheetWO.getDataRange().getValues() : [];
      var ndData = sheetND ? sheetND.getDataRange().getValues() : [];
      
      var sanPham = [];
      if (spData.length > 1) {
        for (var i = 1; i < spData.length; i++) {
          var row = spData[i];
          if (!row[0]) continue;
          sanPham.push({
            MaSP: String(row[0]),
            TenSP: String(row[1] || ""),
            DanhMuc: String(row[2] || ""),
            DonViTinh: String(row[3] || ""),
            SoLuongTon: Number(row[4] || 0),
            TonToiThieu: Number(row[5] || 0),
            HinhAnh: String(row[6] || ""),
            GhiChu: String(row[7] || "")
          });
        }
      }
      
      var workOrdersMap = {};
      var workOrdersOrder = [];
      if (woData && woData.length > 1) {
        for (var k = 1; k < woData.length; k++) {
          var w = woData[k];
          if (!w[0]) continue;
          var maWOKey = String(w[0]).trim().toUpperCase();
          var maSPItem = String(w[1] || "").trim();
          var tenSPItem = String(w[2] || "");
          var yeuCau = Number(w[3] || 0);
          var daPhat = Number(w[4] || 0);
          var conLai = Math.max(0, yeuCau - daPhat);
          var trangThaiItem = daPhat >= yeuCau ? "Đã đủ" : (daPhat > 0 ? "Đang cấp phát" : "Chưa cấp phát");
          var ngayTaoStr = w[6] ? Utilities.formatDate(new Date(w[6]), Session.getScriptTimeZone(), "yyyy-MM-dd HH:mm:ss") : "";
          var ghiChuStr = String(w[7] || "");

          if (!workOrdersMap[maWOKey]) {
            workOrdersMap[maWOKey] = {
              MaWO: String(w[0]).trim(),
              MaSP: maSPItem,
              TenSP: tenSPItem,
              SoLuongYeuCau: 0,
              SoLuongDaPhat: 0,
              SoLuongConLai: 0,
              TrangThai: "Chưa cấp phát",
              NgayTao: ngayTaoStr,
              GhiChu: ghiChuStr,
              items: []
            };
            workOrdersOrder.push(maWOKey);
          }

          var woObj = workOrdersMap[maWOKey];
          woObj.items.push({
            MaSP: maSPItem,
            TenSP: tenSPItem,
            SoLuongYeuCau: yeuCau,
            SoLuongDaPhat: daPhat,
            SoLuongConLai: conLai,
            TrangThai: trangThaiItem
          });
          woObj.SoLuongYeuCau += yeuCau;
          woObj.SoLuongDaPhat += daPhat;
          woObj.SoLuongConLai += conLai;
          if (!woObj.GhiChu && ghiChuStr) woObj.GhiChu = ghiChuStr;
        }
      }

      var workOrders = [];
      for (var m = 0; m < workOrdersOrder.length; m++) {
        var woItem = workOrdersMap[workOrdersOrder[m]];
        if (woItem.SoLuongConLai <= 0 && woItem.items.length > 0) {
          woItem.TrangThai = "Đã đủ";
        } else if (woItem.SoLuongDaPhat > 0) {
          woItem.TrangThai = "Đang cấp phát";
        } else {
          woItem.TrangThai = "Chưa cấp phát";
        }
        workOrders.push(woItem);
      }
      
      var lichSu = [];
      if (lsData && lsData.length > 1) {
        for (var j = lsData.length - 1; j >= 1; j--) {
          var r = lsData[j];
          if (!r[0]) continue;
          lichSu.push({
            MaGiaoDich: String(r[0]),
            NgayGio: Utilities.formatDate(new Date(r[1]), Session.getScriptTimeZone(), "yyyy-MM-dd HH:mm:ss"),
            LoaiGiaoDich: String(r[2] || ""),
            MaSP: String(r[3] || ""),
            TenSP: String(r[4] || ""),
            SoLuong: Number(r[5] || 0),
            MaWO: String(r[6] || ""),
            NguoiThucHien: String(r[7] || ""),
            HinhAnh: String(r[8] || ""),
            GhiChu: String(r[9] || "")
          });
        }
      }

      // Danh sách người dùng (Chỉ trả về cho Admin hoặc Thủ kho)
      var usersList = [];
      if ((userRole === "ADMIN" || userRole === "THU_KHO") && ndData.length > 1) {
        for (var u = 1; u < ndData.length; u++) {
          var uRow = ndData[u];
          if (!uRow[0]) continue;
          var vtro = String(uRow[3] || "NHAN_VIEN").toUpperCase();
          // Quản lý (Thủ kho) chỉ được xem danh sách Nhân viên
          if (userRole === "THU_KHO" && vtro !== "NHAN_VIEN") continue;
          
          usersList.push({
            TenDangNhap: String(uRow[0]),
            HoTen: String(uRow[2] || uRow[0]),
            VaiTro: vtro,
            TrangThai: String(uRow[4] || "HoatDong")
          });
        }
      }
      
      return responseJSON({
        success: true,
        sanPham: sanPham,
        workOrders: workOrders,
        lichSu: lichSu,
        users: usersList
      });
    }
    
    return responseJSON({ success: false, message: "Action không hợp lệ" });
  } catch (err) {
    return responseJSON({ success: false, error: err.toString() });
  } finally {
    lock.releaseLock();
  }
}

// Xử lý POST
function doPost(e) {
  var lock = LockService.getScriptLock();
  if (!lock.tryLock(15000)) {
    return responseJSON({ success: false, message: "Hệ thống đang xử lý giao dịch của người khác, vui lòng bấm lại sau vài giây!" });
  }
  
  try {
    var raw = e.postData.contents;
    var data = JSON.parse(raw);
    var action = data.action;
    var ss = SpreadsheetApp.getActiveSpreadsheet();
    
    var sheetSP = ss.getSheetByName("SanPham");
    var sheetLS = ss.getSheetByName("LichSu");
    var sheetND = ss.getSheetByName("NguoiDung");
    var sheetWO = ss.getSheetByName("WorkOrder");
    
    if (!sheetSP || !sheetLS || !sheetND || !sheetWO) {
      setupDatabase();
      sheetSP = ss.getSheetByName("SanPham");
      sheetLS = ss.getSheetByName("LichSu");
      sheetND = ss.getSheetByName("NguoiDung");
      sheetWO = ss.getSheetByName("WorkOrder");
    }
    
    // 1. ACTION: ĐĂNG NHẬP
    if (action === "login") {
      var username = String(data.username || "").trim().toLowerCase();
      var password = String(data.password || "").trim();
      
      if (!username || !password) {
        return responseJSON({ success: false, message: "Vui lòng nhập Tên đăng nhập và Mật khẩu!" });
      }
      
      var ndValues = sheetND.getDataRange().getValues();
      for (var i = 1; i < ndValues.length; i++) {
        var u = String(ndValues[i][0]).trim().toLowerCase();
        var p = String(ndValues[i][1]).trim();
        var hoten = String(ndValues[i][2] || u);
        var vaitro = String(ndValues[i][3] || "NHAN_VIEN").toUpperCase();
        var trangthai = String(ndValues[i][4] || "HoatDong");
        
        if (u === username && p === password) {
          if (trangthai.toLowerCase() === "khoa" || trangthai.toLowerCase() === "bi_khoa") {
            return responseJSON({ success: false, message: "Tài khoản của bạn đã bị khóa! Liên hệ Quản trị viên." });
          }
          
          return responseJSON({
            success: true,
            user: {
              TenDangNhap: u,
              HoTen: hoten,
              VaiTro: vaitro
            }
          });
        }
      }
      
      return responseJSON({ success: false, message: "Tên đăng nhập hoặc mật khẩu không chính xác!" });
    }

    // 2. ACTION: TẠO TÀI KHOẢN MỚI (PHÂN QUYỀN: ADMIN TẠO QL+NV, QL TẠO NV)
    if (action === "tao_tai_khoan") {
      var callerRole = String(data.callerRole || "").toUpperCase();
      var newUsername = String(data.username || "").trim().toLowerCase();
      var newPassword = String(data.password || "").trim();
      var newHoTen = String(data.hoTen || "").trim();
      var newRole = String(data.role || "NHAN_VIEN").toUpperCase();

      if (!newUsername || !newPassword || !newHoTen) {
        return responseJSON({ success: false, message: "Vui lòng điền đầy đủ Tên đăng nhập, Mật khẩu và Họ tên!" });
      }

      // KIỂM SOÁT PHÂN QUYỀN TẠO TÀI KHOẢN:
      if (callerRole === "ADMIN") {
        // Admin được tạo Quản lý (THU_KHO) và Nhân viên (NHAN_VIEN)
        if (newRole !== "THU_KHO" && newRole !== "NHAN_VIEN") {
          return responseJSON({ success: false, message: "Vai trò không hợp lệ!" });
        }
      } else if (callerRole === "THU_KHO") {
        // Quản lý (Thủ kho) CHỈ ĐƯỢC PHÉP tạo Nhân viên (NHAN_VIEN)
        if (newRole !== "NHAN_VIEN") {
          return responseJSON({ success: false, message: "⛔ Quản lý chỉ có quyền tạo tài khoản Nhân viên!" });
        }
      } else {
        return responseJSON({ success: false, message: "⛔ Bạn không có quyền tạo tài khoản người dùng!" });
      }

      // Kiểm tra trùng username
      var ndValues = sheetND.getDataRange().getValues();
      for (var n = 1; n < ndValues.length; n++) {
        if (String(ndValues[n][0]).trim().toLowerCase() === newUsername) {
          return responseJSON({ success: false, message: "Tên đăng nhập [" + newUsername + "] đã tồn tại trên hệ thống!" });
        }
      }

      // Thêm vào sheet NguoiDung
      sheetND.appendRow([newUsername, newPassword, newHoTen, newRole, "HoatDong", "Tạo bởi " + callerRole]);

      return responseJSON({
        success: true,
        message: "Tạo tài khoản [" + newUsername + "] thành công!"
      });
    }

    // 3. ACTION: XÓA / KHÓA TÀI KHOẢN
    if (action === "xoa_tai_khoan") {
      var callerRole = String(data.callerRole || "").toUpperCase();
      var targetUsername = String(data.targetUsername || "").trim().toLowerCase();

      var ndValues = sheetND.getDataRange().getValues();
      var targetIndex = -1;
      var targetRole = "";

      for (var t = 1; t < ndValues.length; t++) {
        if (String(ndValues[t][0]).trim().toLowerCase() === targetUsername) {
          targetIndex = t + 1;
          targetRole = String(ndValues[t][3] || "").toUpperCase();
          break;
        }
      }

      if (targetIndex === -1) {
        return responseJSON({ success: false, message: "Không tìm thấy tài khoản: " + targetUsername });
      }

      if (targetRole === "ADMIN") {
        return responseJSON({ success: false, message: "Không thể xóa tài khoản Quản trị viên tối cao!" });
      }

      if (callerRole === "THU_KHO" && targetRole !== "NHAN_VIEN") {
        return responseJSON({ success: false, message: "Quản lý chỉ có quyền xóa tài khoản Nhân viên!" });
      }

      sheetND.deleteRow(targetIndex);
      return responseJSON({ success: true, message: "Đã xóa tài khoản [" + targetUsername + "] thành công!" });
    }

    // 4. ACTION: ĐỔI MẬT KHẨU
    if (action === "doi_mat_khau") {
      var username = String(data.username || "").trim().toLowerCase();
      var oldPassword = String(data.oldPassword || "").trim();
      var newPassword = String(data.newPassword || "").trim();
      var callerRole = String(data.callerRole || "").toUpperCase();
      var isResetByAdmin = Boolean(data.isResetByAdmin);

      if (!username || !newPassword) {
        return responseJSON({ success: false, message: "Vui lòng nhập đầy đủ mật khẩu mới!" });
      }

      var ndValues = sheetND.getDataRange().getValues();
      var targetIndex = -1;
      var currentPass = "";
      var targetRole = "";

      for (var pIdx = 1; pIdx < ndValues.length; pIdx++) {
        if (String(ndValues[pIdx][0]).trim().toLowerCase() === username) {
          targetIndex = pIdx + 1; // 1-indexed trong Google Sheet
          currentPass = String(ndValues[pIdx][1]).trim();
          targetRole = String(ndValues[pIdx][3] || "").toUpperCase();
          break;
        }
      }

      if (targetIndex === -1) {
        return responseJSON({ success: false, message: "Không tìm thấy tài khoản: " + username });
      }

      // Nếu người dùng tự đổi mật khẩu, bắt buộc kiểm tra mật khẩu hiện tại
      if (!isResetByAdmin) {
        if (currentPass !== oldPassword) {
          return responseJSON({ success: false, message: "Mật khẩu hiện tại không chính xác!" });
        }
      } else {
        // Quản lý hoặc Admin đặt lại mật khẩu cho cấp dưới
        if (callerRole === "THU_KHO" && targetRole !== "NHAN_VIEN") {
          return responseJSON({ success: false, message: "Quản lý chỉ có quyền đổi mật khẩu cho Nhân viên!" });
        }
        if (targetRole === "ADMIN" && callerRole !== "ADMIN") {
          return responseJSON({ success: false, message: "Không có quyền đổi mật khẩu tài khoản Quản trị viên!" });
        }
      }

      // Cập nhật cột MatKhau (cột B, index 2)
      sheetND.getRange(targetIndex, 2).setValue(newPassword);

      return responseJSON({
        success: true,
        message: "Đã đổi mật khẩu cho tài khoản [" + username + "] thành công!"
      });
    }
    
    // 5. ACTION: GIAO DỊCH NHẬP KHO / XUẤT KHO THEO WORK ORDER
    if (action === "giao_dich") {
      var maSP = String(data.MaSP).trim();
      var loai = data.LoaiGiaoDich;
      var soLuong = Number(data.SoLuong);
      var maWO = String(data.MaWO || "").trim().toUpperCase();
      var nguoi = data.NguoiThucHien || "Nhân viên";
      var hinhAnh = data.HinhAnh || "";
      var ghiChu = data.GhiChu || "";
      
      if (!maSP || isNaN(soLuong) || soLuong <= 0) {
        return responseJSON({ success: false, message: "Mã vật tư hoặc số lượng không hợp lệ" });
      }
      
      var spValues = sheetSP.getDataRange().getValues();
      var spRowIndex = -1;
      var tenSP = "";
      var tonHienTai = 0;
      
      for (var i = 1; i < spValues.length; i++) {
        if (String(spValues[i][0]).trim().toUpperCase() === maSP.toUpperCase()) {
          spRowIndex = i + 1;
          tenSP = spValues[i][1];
          tonHienTai = Number(spValues[i][4]) || 0;
          break;
        }
      }
      
      if (spRowIndex === -1) {
        return responseJSON({ success: false, message: "Không tìm thấy Thùng/Pallet/Spool có mã: " + maSP });
      }
      
      if (loai === "XUAT") {
        if (tonHienTai < soLuong) {
          return responseJSON({ success: false, message: "Tồn kho không đủ! Hiện chỉ còn: " + tonHienTai });
        }
        
        if (maWO) {
          var woValues = sheetWO.getDataRange().getValues();
          var woExists = false;
          var woRowIndex = -1;
          var soLuongYeuCau = 0;
          var soLuongDaPhat = 0;
          
          for (var w = 1; w < woValues.length; w++) {
            if (String(woValues[w][0]).trim().toUpperCase() === maWO) {
              woExists = true;
              if (String(woValues[w][1]).trim().toUpperCase() === maSP.toUpperCase()) {
                woRowIndex = w + 1;
                soLuongYeuCau = Number(woValues[w][3]) || 0;
                soLuongDaPhat = Number(woValues[w][4]) || 0;
                break;
              }
            }
          }
          
          if (!woExists) {
            return responseJSON({ success: false, message: "Không tìm thấy Work Order có mã: " + maWO });
          }
          
          if (woRowIndex === -1) {
            return responseJSON({ success: false, message: "Sai vật tư! Mã [" + maSP + "] không có trong định mức của lệnh " + maWO });
          }
          
          var conThieu = soLuongYeuCau - soLuongDaPhat;
          if (conThieu <= 0) {
            return responseJSON({
              success: false,
              message: "⛔ Vật tư [" + maSP + "] trong lệnh " + maWO + " đã nhận ĐỦ định mức (" + soLuongDaPhat + "/" + soLuongYeuCau + ")! Không được phát thêm."
            });
          }
          
          if (soLuong > conThieu) {
            return responseJSON({
              success: false,
              message: "Số lượng xuất (" + soLuong + ") vượt định mức còn lại của [" + maSP + "] trong lệnh " + maWO + "! Chỉ được phát tối đa: " + conThieu
            });
          }
          
          var soLuongDaPhatMoi = soLuongDaPhat + soLuong;
          var trangThaiMoi = soLuongDaPhatMoi >= soLuongYeuCau ? "Đã đủ" : "Đang cấp phát";
          sheetWO.getRange(woRowIndex, 5).setValue(soLuongDaPhatMoi);
          sheetWO.getRange(woRowIndex, 6).setValue(trangThaiMoi);
        }
      }
      
      var tonMoi = (loai === "NHAP") ? (tonHienTai + soLuong) : (tonHienTai - soLuong);
      sheetSP.getRange(spRowIndex, 5).setValue(tonMoi);
      
      var maGD = (loai === "NHAP" ? "NK-" : "XK-") + Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "yyyyMMdd-HHmmss");
      sheetLS.appendRow([maGD, new Date(), loai === "NHAP" ? "Nhập kho" : "Xuất kho", maSP, tenSP, soLuong, maWO, nguoi, hinhAnh, ghiChu]);
      SpreadsheetApp.flush(); // Đảm bảo ghi xong vào Sheet trước khi nhả khóa cho user kế tiếp
      
      return responseJSON({
        success: true,
        message: (loai === "NHAP" ? "Nhập kho" : "Xuất kho theo " + (maWO ? maWO : "lẻ")) + " thành công!",
        tonMoi: tonMoi,
        maGD: maGD
      });
    }
    
    // 5. ACTION: THAY ĐỔI HÌNH ẢNH & THÔNG TIN SẢN PHẨM
    if (action === "sua_san_pham") {
      var userRole = String(data.userRole || "").toUpperCase();
      if (userRole !== "ADMIN" && userRole !== "THU_KHO") {
        return responseJSON({ success: false, message: "Chỉ Quản trị viên hoặc Thủ kho mới có quyền sửa thông tin/hình ảnh!" });
      }

      var maSP = String(data.MaSP).trim();
      var hinhAnhMoi = String(data.HinhAnh || "");
      var tenSPMoi = data.TenSP ? String(data.TenSP).trim() : "";
      var danhMucMoi = data.DanhMuc || "";
      var donViTinhMoi = data.DonViTinh || "";
      var tonToiThieuMoi = data.TonToiThieu !== undefined ? Number(data.TonToiThieu) : null;
      var ghiChuMoi = data.GhiChu !== undefined ? String(data.GhiChu).trim() : null;

      var spValues = sheetSP.getDataRange().getValues();
      var rowIndex = -1;

      for (var i = 1; i < spValues.length; i++) {
        if (String(spValues[i][0]).trim().toUpperCase() === maSP.toUpperCase()) {
          rowIndex = i + 1;
          break;
        }
      }

      if (rowIndex === -1) {
        return responseJSON({ success: false, message: "Không tìm thấy vật tư có mã: " + maSP });
      }

      if (tenSPMoi) sheetSP.getRange(rowIndex, 2).setValue(tenSPMoi);
      if (danhMucMoi) sheetSP.getRange(rowIndex, 3).setValue(danhMucMoi);
      if (donViTinhMoi) sheetSP.getRange(rowIndex, 4).setValue(donViTinhMoi);
      if (tonToiThieuMoi !== null) sheetSP.getRange(rowIndex, 6).setValue(tonToiThieuMoi);
      if (hinhAnhMoi) sheetSP.getRange(rowIndex, 7).setValue(hinhAnhMoi);
      if (ghiChuMoi !== null) sheetSP.getRange(rowIndex, 8).setValue(ghiChuMoi);

      return responseJSON({
        success: true,
        message: "Cập nhật hình ảnh & thông tin của [" + maSP + "] thành công!"
      });
    }

    // 6. ACTION: XÓA MÃ PN VẬT TƯ KHỎI KHO (CHỈ DÀNH CHO ADMIN)
    if (action === "xoa_san_pham") {
      var userRole = String(data.userRole || "").toUpperCase();
      if (userRole !== "ADMIN") {
        return responseJSON({ success: false, message: "⛔ Chỉ tài khoản Quản trị viên (ADMIN) mới có quyền xóa mã PN vật tư!" });
      }

      var maSP = String(data.MaSP || "").trim();
      if (!maSP) {
        return responseJSON({ success: false, message: "Mã vật tư không hợp lệ!" });
      }

      var spValues = sheetSP.getDataRange().getValues();
      var rowIndex = -1;

      for (var i = 1; i < spValues.length; i++) {
        if (String(spValues[i][0]).trim().toUpperCase() === maSP.toUpperCase()) {
          rowIndex = i + 1;
          break;
        }
      }

      if (rowIndex === -1) {
        return responseJSON({ success: false, message: "Không tìm thấy mã PN " + maSP + " trong bảng tính!" });
      }

      sheetSP.deleteRow(rowIndex);
      return responseJSON({ success: true, message: "Đã xóa vĩnh viễn mã PN [" + maSP + "] khỏi kho!" });
    }

    // 7. ACTION: THÊM WORK ORDER MỚI (HỖ TRỢ NHIỀU VẬT TƯ: THÙNG, SPOOL, PALLET)
    if (action === "them_work_order") {
      var maWO = String(data.MaWO || "").trim().toUpperCase();
      var ghiChu = data.GhiChu || "";
      var items = Array.isArray(data.Items) && data.Items.length > 0
        ? data.Items
        : [{ MaSP: data.MaSP, SoLuongYeuCau: data.SoLuongYeuCau }];
      
      if (!maWO || items.length === 0) {
        return responseJSON({ success: false, message: "Vui lòng nhập Mã WO và ít nhất 1 vật tư!" });
      }
      
      var woValues = sheetWO.getDataRange().getValues();
      for (var w = 1; w < woValues.length; w++) {
        if (String(woValues[w][0]).trim().toUpperCase() === maWO) {
          return responseJSON({ success: false, message: "Mã Work Order " + maWO + " đã tồn tại!" });
        }
      }
      
      var spValues = sheetSP.getDataRange().getValues();
      var spNameMap = {};
      for (var s = 1; s < spValues.length; s++) {
        var spCode = String(spValues[s][0]).trim().toUpperCase();
        if (spCode) spNameMap[spCode] = String(spValues[s][1] || "");
      }

      var seenSP = {};
      var validRows = [];
      for (var idx = 0; idx < items.length; idx++) {
        var itemMaSP = String(items[idx].MaSP || "").trim().toUpperCase();
        var itemQty = Number(items[idx].SoLuongYeuCau);
        if (!itemMaSP || isNaN(itemQty) || itemQty <= 0) {
          return responseJSON({ success: false, message: "Vui lòng chọn đầy đủ vật tư và số lượng > 0 cho từng dòng!" });
        }
        if (seenSP[itemMaSP]) {
          return responseJSON({ success: false, message: "Mã vật tư [" + itemMaSP + "] bị trùng lặp trong cùng một WO!" });
        }
        seenSP[itemMaSP] = true;
        validRows.push({
          maSP: itemMaSP,
          tenSP: spNameMap[itemMaSP] || itemMaSP,
          soLuong: itemQty
        });
      }
      
      var nowDate = new Date();
      for (var rIdx = 0; rIdx < validRows.length; rIdx++) {
        sheetWO.appendRow([maWO, validRows[rIdx].maSP, validRows[rIdx].tenSP, validRows[rIdx].soLuong, 0, "Chưa cấp phát", nowDate, ghiChu]);
      }
      return responseJSON({ success: true, message: "Tạo Lệnh Work Order " + maWO + " (" + validRows.length + " vật tư) thành công!" });
    }

    // 7B. ACTION: THÊM VẬT TƯ VÀO WORK ORDER ĐÃ TẠO TRƯỚC ĐÓ
    if (action === "them_item_work_order") {
      var maWO = String(data.MaWO || "").trim().toUpperCase();
      var items = Array.isArray(data.Items) && data.Items.length > 0
        ? data.Items
        : (data.MaSP ? [{ MaSP: data.MaSP, SoLuongYeuCau: data.SoLuongYeuCau }] : []);

      if (!maWO || items.length === 0) {
        return responseJSON({ success: false, message: "Vui lòng chọn Mã WO và ít nhất 1 vật tư cần thêm!" });
      }

      var woValues = sheetWO.getDataRange().getValues();
      var woExists = false;
      var existingSPs = {};
      var existingNgayTao = new Date();
      var existingGhiChu = "";

      for (var w = 1; w < woValues.length; w++) {
        if (String(woValues[w][0]).trim().toUpperCase() === maWO) {
          if (!woExists) {
            woExists = true;
            if (woValues[w][6]) existingNgayTao = woValues[w][6];
            existingGhiChu = String(woValues[w][7] || "");
          }
          var spInWO = String(woValues[w][1]).trim().toUpperCase();
          if (spInWO) existingSPs[spInWO] = true;
        }
      }

      if (!woExists) {
        return responseJSON({ success: false, message: "Không tìm thấy Work Order có mã: " + maWO });
      }

      var spValues = sheetSP.getDataRange().getValues();
      var spNameMap = {};
      for (var s = 1; s < spValues.length; s++) {
        var spCode = String(spValues[s][0]).trim().toUpperCase();
        if (spCode) spNameMap[spCode] = String(spValues[s][1] || "");
      }

      var seenNew = {};
      var validRows = [];
      for (var idx = 0; idx < items.length; idx++) {
        var itemMaSP = String(items[idx].MaSP || "").trim().toUpperCase();
        var itemQty = Number(items[idx].SoLuongYeuCau);
        if (!itemMaSP || isNaN(itemQty) || itemQty <= 0) {
          return responseJSON({ success: false, message: "Vui lòng chọn đầy đủ vật tư và số lượng > 0 cho từng dòng!" });
        }
        if (existingSPs[itemMaSP]) {
          return responseJSON({ success: false, message: "Vật tư [" + itemMaSP + "] đã tồn tại trong lệnh " + maWO + "!" });
        }
        if (seenNew[itemMaSP]) {
          return responseJSON({ success: false, message: "Mã vật tư [" + itemMaSP + "] bị trùng lặp trong danh sách thêm mới!" });
        }
        seenNew[itemMaSP] = true;
        validRows.push({
          maSP: itemMaSP,
          tenSP: spNameMap[itemMaSP] || itemMaSP,
          soLuong: itemQty
        });
      }

      for (var rIdx = 0; rIdx < validRows.length; rIdx++) {
        sheetWO.appendRow([maWO, validRows[rIdx].maSP, validRows[rIdx].tenSP, validRows[rIdx].soLuong, 0, "Chưa cấp phát", existingNgayTao, existingGhiChu]);
      }
      return responseJSON({ success: true, message: "Đã thêm " + validRows.length + " vật tư vào lệnh " + maWO + "!" });
    }

    // 7C. ACTION: XÓA WORK ORDER (DÀNH CHO THỦ KHO & ADMIN)
    if (action === "xoa_work_order") {
      var userRole = String(data.userRole || "").toUpperCase();
      if (userRole !== "ADMIN" && userRole !== "THU_KHO") {
        return responseJSON({ success: false, message: "⛔ Chỉ Thủ kho hoặc Quản trị viên (ADMIN) mới có quyền xóa Work Order!" });
      }

      var maWO = String(data.MaWO || "").trim().toUpperCase();
      var hoanTraTon = Boolean(data.hoanTraTon);
      var nguoi = String(data.NguoiThucHien || userRole);
      if (!maWO) {
        return responseJSON({ success: false, message: "Mã Work Order không hợp lệ!" });
      }

      var woValues = sheetWO.getDataRange().getValues();
      var spValues = hoanTraTon ? sheetSP.getDataRange().getValues() : null;
      var deletedCount = 0;
      var tongHoanTra = 0;

      for (var w = woValues.length - 1; w >= 1; w--) {
        if (String(woValues[w][0]).trim().toUpperCase() === maWO) {
          var rowMaSP = String(woValues[w][1]).trim();
          var rowDaPhat = Number(woValues[w][4]) || 0;

          if (hoanTraTon && rowDaPhat > 0 && spValues) {
            for (var s = 1; s < spValues.length; s++) {
              if (String(spValues[s][0]).trim().toUpperCase() === rowMaSP.toUpperCase()) {
                var tonCu = Number(spValues[s][4]) || 0;
                var tonMoi = tonCu + rowDaPhat;
                spValues[s][4] = tonMoi;
                sheetSP.getRange(s + 1, 5).setValue(tonMoi);
                var maGD = "HT-" + Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "yyyyMMdd-HHmmss") + "-" + Math.floor(Math.random() * 900 + 100);
                sheetLS.appendRow([maGD, new Date(), "Nhập kho", spValues[s][0], spValues[s][1], rowDaPhat, maWO, nguoi, "", "Hoàn trả tồn do xóa WO " + maWO]);
                tongHoanTra += rowDaPhat;
                break;
              }
            }
          }

          sheetWO.deleteRow(w + 1);
          deletedCount++;
        }
      }

      if (deletedCount === 0) {
        return responseJSON({ success: false, message: "Không tìm thấy Work Order có mã: " + maWO });
      }

      SpreadsheetApp.flush();
      var noteHT = hoanTraTon
        ? (tongHoanTra > 0 ? " Đã hoàn trả tổng +" + tongHoanTra + " vào tồn kho." : " (Chưa phát vật tư nào để hoàn trả).")
        : " (Không hoàn trả tồn kho).";
      return responseJSON({ success: true, message: "Đã xóa vĩnh viễn Work Order [" + maWO + "] (" + deletedCount + " dòng vật tư)!" + noteHT });
    }

    // 7E. ACTION: XÓA 1 VẬT TƯ BỊ TẠO NHẦM KHỎI WORK ORDER (DÀNH CHO THỦ KHO & ADMIN)
    if (action === "xoa_item_work_order") {
      var userRole = String(data.userRole || "").toUpperCase();
      if (userRole !== "ADMIN" && userRole !== "THU_KHO") {
        return responseJSON({ success: false, message: "⛔ Chỉ Thủ kho hoặc Quản trị viên (ADMIN) mới có quyền xóa vật tư khỏi Work Order!" });
      }

      var maWO = String(data.MaWO || "").trim().toUpperCase();
      var maSP = String(data.MaSP || "").trim().toUpperCase();
      var hoanTraTon = Boolean(data.hoanTraTon);
      var nguoi = String(data.NguoiThucHien || userRole);
      if (!maWO || !maSP) {
        return responseJSON({ success: false, message: "Mã Work Order hoặc Mã vật tư không hợp lệ!" });
      }

      var woValues = sheetWO.getDataRange().getValues();
      var spValues = hoanTraTon ? sheetSP.getDataRange().getValues() : null;
      var deletedItemCount = 0;
      var remainingItemsInWO = 0;
      var tongHoanTra = 0;

      for (var w = woValues.length - 1; w >= 1; w--) {
        if (String(woValues[w][0]).trim().toUpperCase() === maWO) {
          if (String(woValues[w][1]).trim().toUpperCase() === maSP) {
            var rowDaPhat = Number(woValues[w][4]) || 0;
            if (hoanTraTon && rowDaPhat > 0 && spValues) {
              for (var s = 1; s < spValues.length; s++) {
                if (String(spValues[s][0]).trim().toUpperCase() === maSP) {
                  var tonCu = Number(spValues[s][4]) || 0;
                  var tonMoi = tonCu + rowDaPhat;
                  spValues[s][4] = tonMoi;
                  sheetSP.getRange(s + 1, 5).setValue(tonMoi);
                  var maGD = "HT-" + Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "yyyyMMdd-HHmmss") + "-" + Math.floor(Math.random() * 900 + 100);
                  sheetLS.appendRow([maGD, new Date(), "Nhập kho", spValues[s][0], spValues[s][1], rowDaPhat, maWO, nguoi, "", "Hoàn trả tồn do xóa vật tư khỏi WO " + maWO]);
                  tongHoanTra += rowDaPhat;
                  break;
                }
              }
            }
            sheetWO.deleteRow(w + 1);
            deletedItemCount++;
          } else {
            remainingItemsInWO++;
          }
        }
      }

      if (deletedItemCount === 0) {
        return responseJSON({ success: false, message: "Không tìm thấy vật tư [" + maSP + "] trong lệnh " + maWO });
      }

      SpreadsheetApp.flush();
      var noteHTItem = hoanTraTon
        ? (tongHoanTra > 0 ? " Đã hoàn trả +" + tongHoanTra + " vào tồn kho." : " (Chưa phát số lượng nào để hoàn trả).")
        : " (Không hoàn trả tồn kho).";
      var msg = (remainingItemsInWO > 0
        ? "Đã xóa vật tư [" + maSP + "] khỏi lệnh " + maWO + "!"
        : "Đã xóa vật tư cuối cùng [" + maSP + "] — lệnh " + maWO + " cũng đã được gỡ bỏ!") + noteHTItem;
      return responseJSON({ success: true, message: msg });
    }

    // 7D. ACTION: CHỈNH SỬA MÃ VẬT TƯ / SỐ LƯỢNG ĐỊNH MỨC TRONG WO (TỪ THỦ KHO TỚI ADMIN)
    if (action === "sua_so_luong_work_order") {
      var userRole = String(data.userRole || "").toUpperCase();
      if (userRole !== "ADMIN" && userRole !== "THU_KHO") {
        return responseJSON({ success: false, message: "⛔ Chỉ Quản trị viên (ADMIN) hoặc Thủ kho mới có quyền sửa vật tư / định mức WO!" });
      }

      var maWO = String(data.MaWO || "").trim().toUpperCase();
      var maSP = String(data.MaSP || "").trim().toUpperCase();
      var maSPMoi = String(data.MaSPMoi || maSP).trim().toUpperCase();
      var cheDoTon = String(data.cheDoTon || "chuyen").trim().toLowerCase();
      var nguoi = String(data.NguoiThucHien || userRole);
      var soLuongMoi = Number(data.SoLuongYeuCau);

      if (!maWO || !maSP || !maSPMoi || isNaN(soLuongMoi) || soLuongMoi <= 0) {
        return responseJSON({ success: false, message: "Mã WO, Mã vật tư hoặc Số lượng định mức mới không hợp lệ!" });
      }

      var woValues = sheetWO.getDataRange().getValues();
      var woRowIndex = -1;
      var soLuongDaPhat = 0;
      var dupExists = false;

      for (var w = 1; w < woValues.length; w++) {
        if (String(woValues[w][0]).trim().toUpperCase() === maWO) {
          var rowCode = String(woValues[w][1]).trim().toUpperCase();
          if (rowCode === maSP && woRowIndex === -1) {
            woRowIndex = w + 1;
            soLuongDaPhat = Number(woValues[w][4]) || 0;
          } else if (maSPMoi !== maSP && rowCode === maSPMoi) {
            dupExists = true;
          }
        }
      }

      if (woRowIndex === -1) {
        return responseJSON({ success: false, message: "Không tìm thấy vật tư [" + maSP + "] trong lệnh " + maWO });
      }

      if (maSPMoi === maSP) {
        if (soLuongMoi < soLuongDaPhat) {
          return responseJSON({
            success: false,
            message: "Số lượng định mức mới (" + soLuongMoi + ") không được nhỏ hơn số lượng đã phát (" + soLuongDaPhat + ")!"
          });
        }
        var trangThaiMoi = soLuongDaPhat >= soLuongMoi ? "Đã đủ" : (soLuongDaPhat > 0 ? "Đang cấp phát" : "Chưa cấp phát");
        sheetWO.getRange(woRowIndex, 4).setValue(soLuongMoi);
        sheetWO.getRange(woRowIndex, 6).setValue(trangThaiMoi);
        SpreadsheetApp.flush();
        return responseJSON({
          success: true,
          message: "Đã cập nhật định mức [" + maSP + "] trong lệnh " + maWO + " thành " + soLuongMoi + "!"
        });
      }

      if (dupExists) {
        return responseJSON({ success: false, message: "Vật tư [" + maSPMoi + "] đã tồn tại trong lệnh " + maWO + "!" });
      }

      var spValues = sheetSP.getDataRange().getValues();
      var oldSpIdx = -1;
      var newSpIdx = -1;
      for (var s = 1; s < spValues.length; s++) {
        var code = String(spValues[s][0]).trim().toUpperCase();
        if (code === maSP) oldSpIdx = s;
        if (code === maSPMoi) newSpIdx = s;
      }
      if (newSpIdx === -1) {
        return responseJSON({ success: false, message: "Không tìm thấy vật tư mới [" + maSPMoi + "] trong kho!" });
      }

      var newCodeReal = String(spValues[newSpIdx][0]).trim();
      var newNameReal = String(spValues[newSpIdx][1] || newCodeReal);
      var newTon = Number(spValues[newSpIdx][4]) || 0;
      var daPhatMoi = 0;
      var msgNote = "";
      var ts = Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "yyyyMMdd-HHmmss");

      if (soLuongDaPhat > 0) {
        if (cheDoTon === "chuyen") {
          if (soLuongMoi < soLuongDaPhat) {
            return responseJSON({ success: false, message: "Định mức mới (" + soLuongMoi + ") không được nhỏ hơn số lượng đã phát (" + soLuongDaPhat + ")!" });
          }
          if (newTon < soLuongDaPhat) {
            return responseJSON({ success: false, message: "Tồn kho mã mới [" + newCodeReal + "] không đủ! Hiện còn: " + newTon + ", cần: " + soLuongDaPhat });
          }
          if (oldSpIdx !== -1) {
            var oldTonMoi = (Number(spValues[oldSpIdx][4]) || 0) + soLuongDaPhat;
            sheetSP.getRange(oldSpIdx + 1, 5).setValue(oldTonMoi);
            sheetLS.appendRow(["HT-" + ts + "-1", new Date(), "Nhập kho", spValues[oldSpIdx][0], spValues[oldSpIdx][1], soLuongDaPhat, maWO, nguoi, "", "Hoàn trả tồn do đổi mã VT sang " + newCodeReal + " (WO " + maWO + ")"]);
          }
          sheetSP.getRange(newSpIdx + 1, 5).setValue(newTon - soLuongDaPhat);
          sheetLS.appendRow(["DC-" + ts + "-2", new Date(), "Xuất kho", newCodeReal, newNameReal, soLuongDaPhat, maWO, nguoi, "", "Điều chuyển phát từ mã " + maSP + " (WO " + maWO + ")"]);
          daPhatMoi = soLuongDaPhat;
          msgNote = " (Đã hoàn +" + soLuongDaPhat + " mã cũ và trừ -" + soLuongDaPhat + " mã mới).";
        } else if (cheDoTon === "hoan_cu") {
          if (oldSpIdx !== -1) {
            var oldTonMoi2 = (Number(spValues[oldSpIdx][4]) || 0) + soLuongDaPhat;
            sheetSP.getRange(oldSpIdx + 1, 5).setValue(oldTonMoi2);
            sheetLS.appendRow(["HT-" + ts + "-1", new Date(), "Nhập kho", spValues[oldSpIdx][0], spValues[oldSpIdx][1], soLuongDaPhat, maWO, nguoi, "", "Hoàn trả tồn do đổi mã VT sang " + newCodeReal + " (WO " + maWO + ")"]);
          }
          daPhatMoi = 0;
          msgNote = " (Đã hoàn +" + soLuongDaPhat + " mã cũ, mã mới đặt Đã phát = 0).";
        } else {
          daPhatMoi = 0;
          msgNote = " (Không thay đổi tồn kho, mã mới đặt Đã phát = 0).";
        }
      }

      var ttMoi = daPhatMoi >= soLuongMoi ? "Đã đủ" : (daPhatMoi > 0 ? "Đang cấp phát" : "Chưa cấp phát");
      sheetWO.getRange(woRowIndex, 2).setValue(newCodeReal);
      sheetWO.getRange(woRowIndex, 3).setValue(newNameReal);
      sheetWO.getRange(woRowIndex, 4).setValue(soLuongMoi);
      sheetWO.getRange(woRowIndex, 5).setValue(daPhatMoi);
      sheetWO.getRange(woRowIndex, 6).setValue(ttMoi);
      SpreadsheetApp.flush();

      return responseJSON({
        success: true,
        message: "Đã đổi [" + maSP + "] → [" + newCodeReal + "] (định mức " + soLuongMoi + ") trong lệnh " + maWO + "!" + msgNote
      });
    }
    
    // 8. ACTION: THÊM THÙNG / PALLET / SPOOL MỚI
    if (action === "them_san_pham") {
      var userRole = String(data.userRole || "").toUpperCase();
      if (userRole !== "ADMIN" && userRole !== "THU_KHO") {
        return responseJSON({ success: false, message: "Chỉ Quản trị viên hoặc Thủ kho mới có quyền thêm mã mới!" });
      }
      
      var maSP = String(data.MaSP).trim();
      var tenSP = String(data.TenSP).trim();
      var danhMuc = data.DanhMuc || "Thùng (Box)";
      
      if (!maSP || !tenSP) {
        return responseJSON({ success: false, message: "Vui lòng nhập Mã và Tên quy cách!" });
      }
      
      var spValues = sheetSP.getDataRange().getValues();
      for (var i = 1; i < spValues.length; i++) {
        if (String(spValues[i][0]).trim().toUpperCase() === maSP.toUpperCase()) {
          return responseJSON({ success: false, message: "Mã vật tư này đã tồn tại!" });
        }
      }
      
      sheetSP.appendRow([
        maSP,
        tenSP,
        danhMuc,
        data.DonViTinh || "Cái",
        Number(data.SoLuongTon) || 0,
        Number(data.TonToiThieu) || 5,
        data.HinhAnh || "",
        data.GhiChu || ""
      ]);
      
      return responseJSON({ success: true, message: "Thêm thành công vào kho " + danhMuc + "!" });
    }
    
    return responseJSON({ success: false, message: "Action không xác định" });
  } catch (err) {
    return responseJSON({ success: false, error: err.toString() });
  } finally {
    lock.releaseLock();
  }
}

function responseJSON(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}
