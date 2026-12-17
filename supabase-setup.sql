-- ============================================================================
-- SMARTKHO - SUPABASE POSTGRESQL + REALTIME SETUP SCRIPT
-- Dán toàn bộ nội dung file này vào mục "SQL Editor" trên Supabase và bấm "Run"
-- (Script an toàn 100%, có thể chạy lại nhiều lần không báo lỗi trùng lặp)
-- ============================================================================

-- 1. TẠO 4 BẢNG DỮ LIỆU CHÍNH
CREATE TABLE IF NOT EXISTS public.nguoi_dung (
  ten_dang_nhap TEXT PRIMARY KEY,
  mat_khau TEXT NOT NULL,
  ho_ten TEXT NOT NULL,
  vai_tro TEXT NOT NULL DEFAULT 'NHAN_VIEN',
  trang_thai TEXT NOT NULL DEFAULT 'HoatDong',
  ghi_chu TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.san_pham (
  ma_sp TEXT PRIMARY KEY,
  ten_sp TEXT NOT NULL,
  danh_muc TEXT NOT NULL DEFAULT 'Thùng (Box)',
  don_vi_tinh TEXT NOT NULL DEFAULT 'Cái',
  so_luong_ton INTEGER NOT NULL DEFAULT 0,
  ton_toi_thieu INTEGER NOT NULL DEFAULT 5,
  hinh_anh TEXT DEFAULT '',
  ghi_chu TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.work_order (
  id BIGSERIAL PRIMARY KEY,
  ma_wo TEXT NOT NULL,
  ma_sp TEXT NOT NULL,
  ten_sp TEXT DEFAULT '',
  so_luong_yeu_cau INTEGER NOT NULL DEFAULT 0,
  so_luong_da_phat INTEGER NOT NULL DEFAULT 0,
  trang_thai TEXT NOT NULL DEFAULT 'Chưa cấp phát',
  ngay_tao TEXT DEFAULT '',
  ghi_chu TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (ma_wo, ma_sp)
);

CREATE INDEX IF NOT EXISTS idx_work_order_ma_wo ON public.work_order (ma_wo);

CREATE TABLE IF NOT EXISTS public.lich_su (
  id BIGSERIAL PRIMARY KEY,
  ma_giao_dich TEXT NOT NULL,
  ngay_gio TEXT NOT NULL,
  loai_giao_dich TEXT NOT NULL,
  ma_sp TEXT NOT NULL,
  ten_sp TEXT DEFAULT '',
  so_luong INTEGER NOT NULL,
  ma_wo TEXT DEFAULT '',
  nguoi_thuc_hien TEXT DEFAULT '',
  hinh_anh TEXT DEFAULT '',
  ghi_chu TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (ma_giao_dich, ma_sp, ngay_gio)
);

CREATE INDEX IF NOT EXISTS idx_lich_su_id_desc ON public.lich_su (id DESC);

-- 2. KHỞI TẠO 3 TÀI KHOẢN MẶC ĐỊNH BAN ĐẦU (Không ghi đè nếu đã tồn tại)
INSERT INTO public.nguoi_dung (ten_dang_nhap, mat_khau, ho_ten, vai_tro, trang_thai, ghi_chu)
VALUES
  ('admin', '123456', 'Quản Lý Kho (Admin)', 'ADMIN', 'HoatDong', 'Tài khoản khởi tạo'),
  ('thukho', '123456', 'Thủ Kho Vật Tư', 'THU_KHO', 'HoatDong', 'Tài khoản khởi tạo'),
  ('nhanvien', '123456', 'Nhân Viên Cấp Phát', 'NHAN_VIEN', 'HoatDong', 'Tài khoản khởi tạo')
ON CONFLICT (ten_dang_nhap) DO NOTHING;

-- 3. BẢO MẬT ROW LEVEL SECURITY (RLS)
-- Bảng nguoi_dung bị khóa đọc trực tiếp từ trình duyệt để bảo vệ mật khẩu 100%
ALTER TABLE public.nguoi_dung ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.san_pham ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.work_order ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lich_su ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "allow_read_san_pham" ON public.san_pham;
CREATE POLICY "allow_read_san_pham" ON public.san_pham FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "allow_read_work_order" ON public.work_order;
CREATE POLICY "allow_read_work_order" ON public.work_order FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "allow_read_lich_su" ON public.lich_su;
CREATE POLICY "allow_read_lich_su" ON public.lich_su FOR SELECT TO anon, authenticated USING (true);

-- 4. BẬT REALTIME LIVE CHO 3 BẢNG KHO, WO, LỊCH SỬ
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'san_pham'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.san_pham;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'work_order'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.work_order;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'lich_su'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.lich_su;
  END IF;
END $$;

-- 5. HÀM RPC XỬ LÝ TOÀN BỘ NGHIỆP VỤ & KHÓA DÒNG CHỐNG XUẤT LỐ (ACID TRANSACTION)
CREATE OR REPLACE FUNCTION public.smartkho_api(payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_action TEXT := COALESCE(payload->>'action', 'get_all');
  v_user_role TEXT := UPPER(COALESCE(payload->>'userRole', payload->>'role', payload->>'callerRole', ''));
  v_now_vn TEXT := to_char(NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYY-MM-DD HH24:MI:SS');
  v_ma_gd_ts TEXT := to_char(NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYYMMDD-HH24MISS');

  -- Biến tạm dùng chung
  v_username TEXT;
  v_password TEXT;
  v_old_pass TEXT;
  v_new_pass TEXT;
  v_ho_ten TEXT;
  v_target_role TEXT;
  v_is_reset BOOLEAN;
  v_nd RECORD;
  v_sp RECORD;
  v_sp_moi RECORD;
  v_wo RECORD;

  v_ma_sp TEXT;
  v_ma_sp_moi TEXT;
  v_che_do_ton TEXT;
  v_ten_sp TEXT;
  v_danh_muc TEXT;
  v_dvt TEXT;
  v_so_luong INTEGER;
  v_ton_min INTEGER;
  v_hinh_anh TEXT;
  v_ghi_chu TEXT;
  v_loai TEXT;
  v_ma_wo TEXT;
  v_nguoi TEXT;
  v_con_thieu INTEGER;
  v_da_phat_moi INTEGER;
  v_ton_moi INTEGER;
  v_trang_thai_moi TEXT;
  v_ma_gd TEXT;
  v_wo_exists BOOLEAN;
  v_existing_ngay_tao TEXT;
  v_existing_ghi_chu TEXT;
  v_deleted_count INTEGER;
  v_remaining_count INTEGER;
  v_hoan_tra_ton BOOLEAN;
  v_tong_hoan_tra INTEGER;
  v_msg_hoan_tra TEXT;

  v_item jsonb;
  v_wo_entry jsonb;
  v_items_arr jsonb;

  v_san_pham_json jsonb;
  v_wo_json jsonb;
  v_lich_su_json jsonb;
  v_users_json jsonb;
BEGIN
  -- ==========================================================================
  -- ACTION 0: LẤY TOÀN BỘ DỮ LIỆU ĐỒNG BỘ (get_all)
  -- ==========================================================================
  IF v_action = 'get_all' THEN
    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'MaSP', sp.ma_sp,
        'TenSP', sp.ten_sp,
        'DanhMuc', sp.danh_muc,
        'DonViTinh', sp.don_vi_tinh,
        'SoLuongTon', sp.so_luong_ton,
        'TonToiThieu', sp.ton_toi_thieu,
        'HinhAnh', sp.hinh_anh,
        'GhiChu', sp.ghi_chu
      ) ORDER BY sp.created_at ASC, sp.ma_sp ASC
    ), '[]'::jsonb) INTO v_san_pham_json
    FROM public.san_pham sp;

    SELECT COALESCE(jsonb_agg(wo_grouped ORDER BY first_id DESC), '[]'::jsonb)
    INTO v_wo_json
    FROM (
      SELECT
        UPPER(w.ma_wo) AS wo_key,
        MIN(w.id) AS first_id,
        jsonb_build_object(
          'MaWO', MAX(w.ma_wo),
          'NgayTao', COALESCE(MAX(NULLIF(w.ngay_tao, '')), ''),
          'GhiChu', COALESCE(MAX(NULLIF(w.ghi_chu, '')), ''),
          'SoLuongYeuCau', SUM(w.so_luong_yeu_cau),
          'SoLuongDaPhat', SUM(w.so_luong_da_phat),
          'SoLuongConLai', SUM(GREATEST(0, w.so_luong_yeu_cau - w.so_luong_da_phat)),
          'TrangThai', CASE
            WHEN SUM(GREATEST(0, w.so_luong_yeu_cau - w.so_luong_da_phat)) <= 0 THEN 'Đã đủ'
            WHEN SUM(w.so_luong_da_phat) > 0 THEN 'Đang cấp phát'
            ELSE 'Chưa cấp phát'
          END,
          'items', jsonb_agg(
            jsonb_build_object(
              'MaSP', w.ma_sp,
              'TenSP', w.ten_sp,
              'SoLuongYeuCau', w.so_luong_yeu_cau,
              'SoLuongDaPhat', w.so_luong_da_phat,
              'SoLuongConLai', GREATEST(0, w.so_luong_yeu_cau - w.so_luong_da_phat),
              'TrangThai', CASE
                WHEN w.so_luong_da_phat >= w.so_luong_yeu_cau THEN 'Đã đủ'
                WHEN w.so_luong_da_phat > 0 THEN 'Đang cấp phát'
                ELSE 'Chưa cấp phát'
              END
            ) ORDER BY w.id ASC
          )
        ) AS wo_grouped
      FROM public.work_order w
      GROUP BY UPPER(w.ma_wo)
    ) sub;

    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'MaGiaoDich', ls.ma_giao_dich,
        'NgayGio', ls.ngay_gio,
        'LoaiGiaoDich', ls.loai_giao_dich,
        'MaSP', ls.ma_sp,
        'TenSP', ls.ten_sp,
        'SoLuong', ls.so_luong,
        'MaWO', ls.ma_wo,
        'NguoiThucHien', ls.nguoi_thuc_hien,
        'HinhAnh', ls.hinh_anh,
        'GhiChu', ls.ghi_chu
      ) ORDER BY ls.id DESC
    ), '[]'::jsonb) INTO v_lich_su_json
    FROM (
      SELECT * FROM public.lich_su ORDER BY id DESC LIMIT 3000
    ) ls;

    IF v_user_role IN ('ADMIN', 'THU_KHO') THEN
      SELECT COALESCE(jsonb_agg(
        jsonb_build_object(
          'TenDangNhap', u.ten_dang_nhap,
          'HoTen', u.ho_ten,
          'VaiTro', UPPER(u.vai_tro),
          'TrangThai', u.trang_thai
        ) ORDER BY u.created_at ASC
      ), '[]'::jsonb) INTO v_users_json
      FROM public.nguoi_dung u
      WHERE (v_user_role = 'ADMIN') OR (v_user_role = 'THU_KHO' AND UPPER(u.vai_tro) = 'NHAN_VIEN');
    ELSE
      v_users_json := '[]'::jsonb;
    END IF;

    RETURN jsonb_build_object(
      'success', true,
      'sanPham', v_san_pham_json,
      'workOrders', v_wo_json,
      'lichSu', v_lich_su_json,
      'users', v_users_json
    );
  END IF;

  -- ==========================================================================
  -- ACTION 1: ĐĂNG NHẬP (login)
  -- ==========================================================================
  IF v_action = 'login' THEN
    v_username := LOWER(BTRIM(COALESCE(payload->>'username', '')));
    v_password := BTRIM(COALESCE(payload->>'password', ''));

    IF v_username = '' OR v_password = '' THEN
      RETURN jsonb_build_object('success', false, 'message', 'Vui lòng nhập Tên đăng nhập và Mật khẩu!');
    END IF;

    SELECT * INTO v_nd FROM public.nguoi_dung WHERE LOWER(ten_dang_nhap) = v_username;
    IF NOT FOUND OR v_nd.mat_khau <> v_password THEN
      RETURN jsonb_build_object('success', false, 'message', 'Tên đăng nhập hoặc mật khẩu không chính xác!');
    END IF;

    IF LOWER(v_nd.trang_thai) IN ('khoa', 'bi_khoa') THEN
      RETURN jsonb_build_object('success', false, 'message', 'Tài khoản của bạn đã bị khóa! Liên hệ Quản trị viên.');
    END IF;

    RETURN jsonb_build_object(
      'success', true,
      'user', jsonb_build_object(
        'TenDangNhap', v_nd.ten_dang_nhap,
        'HoTen', v_nd.ho_ten,
        'VaiTro', UPPER(v_nd.vai_tro)
      )
    );
  END IF;

  -- ==========================================================================
  -- ACTION 2: TẠO TÀI KHOẢN (tao_tai_khoan)
  -- ==========================================================================
  IF v_action = 'tao_tai_khoan' THEN
    v_user_role := UPPER(COALESCE(payload->>'callerRole', ''));
    v_username := LOWER(BTRIM(COALESCE(payload->>'username', '')));
    v_password := BTRIM(COALESCE(payload->>'password', ''));
    v_ho_ten := BTRIM(COALESCE(payload->>'hoTen', ''));
    v_target_role := UPPER(BTRIM(COALESCE(payload->>'role', 'NHAN_VIEN')));

    IF v_username = '' OR v_password = '' OR v_ho_ten = '' THEN
      RETURN jsonb_build_object('success', false, 'message', 'Vui lòng điền đầy đủ Tên đăng nhập, Mật khẩu và Họ tên!');
    END IF;

    IF v_user_role = 'ADMIN' THEN
      IF v_target_role NOT IN ('THU_KHO', 'NHAN_VIEN') THEN
        RETURN jsonb_build_object('success', false, 'message', 'Vai trò không hợp lệ!');
      END IF;
    ELSIF v_user_role = 'THU_KHO' THEN
      IF v_target_role <> 'NHAN_VIEN' THEN
        RETURN jsonb_build_object('success', false, 'message', '⛔ Quản lý chỉ có quyền tạo tài khoản Nhân viên!');
      END IF;
    ELSE
      RETURN jsonb_build_object('success', false, 'message', '⛔ Bạn không có quyền tạo tài khoản người dùng!');
    END IF;

    IF EXISTS (SELECT 1 FROM public.nguoi_dung WHERE LOWER(ten_dang_nhap) = v_username) THEN
      RETURN jsonb_build_object('success', false, 'message', 'Tên đăng nhập [' || v_username || '] đã tồn tại trên hệ thống!');
    END IF;

    INSERT INTO public.nguoi_dung (ten_dang_nhap, mat_khau, ho_ten, vai_tro, trang_thai, ghi_chu)
    VALUES (v_username, v_password, v_ho_ten, v_target_role, 'HoatDong', 'Tạo bởi ' || v_user_role);

    RETURN jsonb_build_object('success', true, 'message', 'Tạo tài khoản [' || v_username || '] thành công!');
  END IF;

  -- ==========================================================================
  -- ACTION 3: XÓA TÀI KHOẢN (xoa_tai_khoan)
  -- ==========================================================================
  IF v_action = 'xoa_tai_khoan' THEN
    v_user_role := UPPER(COALESCE(payload->>'callerRole', ''));
    v_username := LOWER(BTRIM(COALESCE(payload->>'targetUsername', '')));

    SELECT * INTO v_nd FROM public.nguoi_dung WHERE LOWER(ten_dang_nhap) = v_username;
    IF NOT FOUND THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy tài khoản: ' || v_username);
    END IF;

    IF UPPER(v_nd.vai_tro) = 'ADMIN' THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không thể xóa tài khoản Quản trị viên tối cao!');
    END IF;

    IF v_user_role = 'THU_KHO' AND UPPER(v_nd.vai_tro) <> 'NHAN_VIEN' THEN
      RETURN jsonb_build_object('success', false, 'message', 'Quản lý chỉ có quyền xóa tài khoản Nhân viên!');
    END IF;

    IF v_user_role NOT IN ('ADMIN', 'THU_KHO') THEN
      RETURN jsonb_build_object('success', false, 'message', 'Bạn không có quyền xóa tài khoản!');
    END IF;

    DELETE FROM public.nguoi_dung WHERE LOWER(ten_dang_nhap) = v_username;
    RETURN jsonb_build_object('success', true, 'message', 'Đã xóa tài khoản [' || v_username || '] thành công!');
  END IF;

  -- ==========================================================================
  -- ACTION 4: ĐỔI / ĐẶT LẠI MẬT KHẨU (doi_mat_khau)
  -- ==========================================================================
  IF v_action = 'doi_mat_khau' THEN
    v_username := LOWER(BTRIM(COALESCE(payload->>'username', '')));
    v_old_pass := BTRIM(COALESCE(payload->>'oldPassword', ''));
    v_new_pass := BTRIM(COALESCE(payload->>'newPassword', ''));
    v_user_role := UPPER(COALESCE(payload->>'callerRole', ''));
    v_is_reset := COALESCE((payload->>'isResetByAdmin')::boolean, false);

    IF v_username = '' OR v_new_pass = '' THEN
      RETURN jsonb_build_object('success', false, 'message', 'Vui lòng nhập đầy đủ mật khẩu mới!');
    END IF;

    SELECT * INTO v_nd FROM public.nguoi_dung WHERE LOWER(ten_dang_nhap) = v_username;
    IF NOT FOUND THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy tài khoản: ' || v_username);
    END IF;

    IF v_is_reset THEN
      IF v_user_role = 'ADMIN' THEN
        NULL;
      ELSIF v_user_role = 'THU_KHO' AND UPPER(v_nd.vai_tro) = 'NHAN_VIEN' THEN
        NULL;
      ELSE
        RETURN jsonb_build_object('success', false, 'message', '⛔ Bạn không có quyền đặt lại mật khẩu của tài khoản này!');
      END IF;
    ELSE
      IF v_nd.mat_khau <> v_old_pass THEN
        RETURN jsonb_build_object('success', false, 'message', 'Mật khẩu hiện tại không chính xác!');
      END IF;
    END IF;

    UPDATE public.nguoi_dung SET mat_khau = v_new_pass WHERE LOWER(ten_dang_nhap) = v_username;
    RETURN jsonb_build_object('success', true, 'message', 'Đổi mật khẩu thành công!');
  END IF;

  -- ==========================================================================
  -- ACTION 5: GIAO DỊCH XUẤT / NHẬP KHO (giao_dich) - KHÓA DÒNG FOR UPDATE
  -- ==========================================================================
  IF v_action = 'giao_dich' THEN
    v_ma_sp := BTRIM(COALESCE(payload->>'MaSP', ''));
    v_loai := UPPER(BTRIM(COALESCE(payload->>'LoaiGiaoDich', 'XUAT')));
    v_so_luong := COALESCE((payload->>'SoLuong')::integer, 0);
    v_ma_wo := UPPER(BTRIM(COALESCE(payload->>'MaWO', '')));
    v_nguoi := COALESCE(NULLIF(BTRIM(payload->>'NguoiThucHien'), ''), 'Nhân viên');
    v_hinh_anh := COALESCE(payload->>'HinhAnh', '');
    v_ghi_chu := COALESCE(payload->>'GhiChu', '');

    IF v_ma_sp = '' OR v_so_luong <= 0 THEN
      RETURN jsonb_build_object('success', false, 'message', 'Mã vật tư hoặc số lượng không hợp lệ!');
    END IF;

    -- Khóa dòng vật tư (FOR UPDATE) để chống 2 người xuất lố cùng lúc
    SELECT * INTO v_sp FROM public.san_pham WHERE UPPER(ma_sp) = UPPER(v_ma_sp) FOR UPDATE;
    IF NOT FOUND THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy Thùng/Pallet/Spool có mã: ' || v_ma_sp);
    END IF;

    IF v_loai = 'XUAT' THEN
      IF v_sp.so_luong_ton < v_so_luong THEN
        RETURN jsonb_build_object('success', false, 'message', 'Tồn kho không đủ! Hiện chỉ còn: ' || v_sp.so_luong_ton);
      END IF;

      IF v_ma_wo <> '' THEN
        SELECT EXISTS(SELECT 1 FROM public.work_order WHERE UPPER(ma_wo) = v_ma_wo) INTO v_wo_exists;
        IF NOT v_wo_exists THEN
          RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy Work Order có mã: ' || v_ma_wo);
        END IF;

        -- Khóa dòng (MaWO, MaSP) trong Work Order (FOR UPDATE)
        SELECT * INTO v_wo FROM public.work_order
        WHERE UPPER(ma_wo) = v_ma_wo AND UPPER(ma_sp) = UPPER(v_ma_sp)
        FOR UPDATE;

        IF NOT FOUND THEN
          RETURN jsonb_build_object('success', false, 'message', 'Sai vật tư! Mã [' || v_ma_sp || '] không có trong định mức của lệnh ' || v_ma_wo);
        END IF;

        v_con_thieu := v_wo.so_luong_yeu_cau - v_wo.so_luong_da_phat;
        IF v_con_thieu <= 0 THEN
          RETURN jsonb_build_object(
            'success', false,
            'message', '⛔ Vật tư [' || v_ma_sp || '] trong lệnh ' || v_ma_wo || ' đã nhận ĐỦ định mức (' || v_wo.so_luong_da_phat || '/' || v_wo.so_luong_yeu_cau || ')! Không được phát thêm.'
          );
        END IF;

        IF v_so_luong > v_con_thieu THEN
          RETURN jsonb_build_object(
            'success', false,
            'message', 'Số lượng xuất (' || v_so_luong || ') vượt định mức còn lại của [' || v_ma_sp || '] trong lệnh ' || v_ma_wo || '! Chỉ được phát tối đa: ' || v_con_thieu
          );
        END IF;

        v_da_phat_moi := v_wo.so_luong_da_phat + v_so_luong;
        v_trang_thai_moi := CASE WHEN v_da_phat_moi >= v_wo.so_luong_yeu_cau THEN 'Đã đủ' ELSE 'Đang cấp phát' END;

        UPDATE public.work_order
        SET so_luong_da_phat = v_da_phat_moi, trang_thai = v_trang_thai_moi
        WHERE id = v_wo.id;
      END IF;
    END IF;

    v_ton_moi := CASE WHEN v_loai = 'NHAP' THEN v_sp.so_luong_ton + v_so_luong ELSE v_sp.so_luong_ton - v_so_luong END;
    UPDATE public.san_pham SET so_luong_ton = v_ton_moi WHERE ma_sp = v_sp.ma_sp;

    v_ma_gd := (CASE WHEN v_loai = 'NHAP' THEN 'NK-' ELSE 'XK-' END) || v_ma_gd_ts || '-' || UPPER(SUBSTR(MD5(RANDOM()::TEXT), 1, 3));
    INSERT INTO public.lich_su (ma_giao_dich, ngay_gio, loai_giao_dich, ma_sp, ten_sp, so_luong, ma_wo, nguoi_thuc_hien, hinh_anh, ghi_chu)
    VALUES (
      v_ma_gd,
      v_now_vn,
      CASE WHEN v_loai = 'NHAP' THEN 'Nhập kho' ELSE 'Xuất kho' END,
      v_sp.ma_sp,
      v_sp.ten_sp,
      v_so_luong,
      v_ma_wo,
      v_nguoi,
      v_hinh_anh,
      v_ghi_chu
    );

    RETURN jsonb_build_object(
      'success', true,
      'message', (CASE WHEN v_loai = 'NHAP' THEN 'Nhập kho' ELSE 'Xuất kho theo ' || CASE WHEN v_ma_wo <> '' THEN v_ma_wo ELSE 'lẻ' END END) || ' thành công!',
      'tonMoi', v_ton_moi,
      'maGD', v_ma_gd
    );
  END IF;

  -- ==========================================================================
  -- ACTION 6: THÊM / SỬA / XÓA VẬT TƯ KHO (them_san_pham, sua_san_pham, xoa_san_pham)
  -- ==========================================================================
  IF v_action = 'them_san_pham' THEN
    IF v_user_role NOT IN ('ADMIN', 'THU_KHO') THEN
      RETURN jsonb_build_object('success', false, 'message', 'Chỉ Quản trị viên hoặc Thủ kho mới có quyền thêm mã mới!');
    END IF;

    v_ma_sp := BTRIM(COALESCE(payload->>'MaSP', ''));
    v_ten_sp := BTRIM(COALESCE(payload->>'TenSP', ''));
    v_danh_muc := COALESCE(NULLIF(BTRIM(payload->>'DanhMuc'), ''), 'Thùng (Box)');
    v_dvt := COALESCE(NULLIF(BTRIM(payload->>'DonViTinh'), ''), 'Cái');
    v_so_luong := COALESCE((payload->>'SoLuongTon')::integer, 0);
    v_ton_min := COALESCE((payload->>'TonToiThieu')::integer, 5);
    v_hinh_anh := COALESCE(payload->>'HinhAnh', '');
    v_ghi_chu := COALESCE(payload->>'GhiChu', '');

    IF v_ma_sp = '' OR v_ten_sp = '' THEN
      RETURN jsonb_build_object('success', false, 'message', 'Vui lòng nhập Mã và Tên quy cách!');
    END IF;

    IF EXISTS (SELECT 1 FROM public.san_pham WHERE UPPER(ma_sp) = UPPER(v_ma_sp)) THEN
      RETURN jsonb_build_object('success', false, 'message', 'Mã vật tư này đã tồn tại!');
    END IF;

    INSERT INTO public.san_pham (ma_sp, ten_sp, danh_muc, don_vi_tinh, so_luong_ton, ton_toi_thieu, hinh_anh, ghi_chu)
    VALUES (v_ma_sp, v_ten_sp, v_danh_muc, v_dvt, v_so_luong, v_ton_min, v_hinh_anh, v_ghi_chu);

    RETURN jsonb_build_object('success', true, 'message', 'Đã thêm vào kho thành công!');
  END IF;

  IF v_action = 'sua_san_pham' THEN
    IF v_user_role NOT IN ('ADMIN', 'THU_KHO') THEN
      RETURN jsonb_build_object('success', false, 'message', 'Chỉ Quản trị viên hoặc Thủ kho mới có quyền sửa thông tin/hình ảnh!');
    END IF;

    v_ma_sp := BTRIM(COALESCE(payload->>'MaSP', ''));
    SELECT * INTO v_sp FROM public.san_pham WHERE UPPER(ma_sp) = UPPER(v_ma_sp);
    IF NOT FOUND THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy vật tư có mã: ' || v_ma_sp);
    END IF;

    UPDATE public.san_pham
    SET
      ten_sp = COALESCE(NULLIF(BTRIM(payload->>'TenSP'), ''), ten_sp),
      danh_muc = COALESCE(NULLIF(BTRIM(payload->>'DanhMuc'), ''), danh_muc),
      don_vi_tinh = COALESCE(NULLIF(BTRIM(payload->>'DonViTinh'), ''), don_vi_tinh),
      ton_toi_thieu = CASE WHEN payload ? 'TonToiThieu' THEN COALESCE((payload->>'TonToiThieu')::integer, ton_toi_thieu) ELSE ton_toi_thieu END,
      hinh_anh = COALESCE(NULLIF(payload->>'HinhAnh', ''), hinh_anh),
      ghi_chu = CASE WHEN payload ? 'GhiChu' THEN COALESCE(payload->>'GhiChu', '') ELSE ghi_chu END
    WHERE ma_sp = v_sp.ma_sp;

    RETURN jsonb_build_object('success', true, 'message', 'Cập nhật hình ảnh & thông tin của [' || v_ma_sp || '] thành công!');
  END IF;

  IF v_action = 'xoa_san_pham' THEN
    IF v_user_role <> 'ADMIN' THEN
      RETURN jsonb_build_object('success', false, 'message', '⛔ Chỉ tài khoản Quản trị viên (ADMIN) mới có quyền xóa mã PN vật tư!');
    END IF;

    v_ma_sp := BTRIM(COALESCE(payload->>'MaSP', ''));
    DELETE FROM public.san_pham WHERE UPPER(ma_sp) = UPPER(v_ma_sp);
    GET DIAGNOSTICS v_deleted_count = ROW_COUNT;

    IF v_deleted_count = 0 THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy mã PN ' || v_ma_sp || ' trong kho!');
    END IF;

    RETURN jsonb_build_object('success', true, 'message', 'Đã xóa vĩnh viễn mã PN [' || v_ma_sp || '] khỏi kho!');
  END IF;

  -- ==========================================================================
  -- ACTION 7: QUẢN LÝ WORK ORDER (Tạo mới, Thêm item, Sửa SL, Xóa item, Xóa WO)
  -- ==========================================================================
  IF v_action = 'them_work_order' THEN
    v_ma_wo := UPPER(BTRIM(COALESCE(payload->>'MaWO', '')));
    v_ghi_chu := COALESCE(payload->>'GhiChu', '');
    v_items_arr := CASE
      WHEN jsonb_typeof(payload->'Items') = 'array' AND jsonb_array_length(payload->'Items') > 0 THEN payload->'Items'
      WHEN COALESCE(payload->>'MaSP', '') <> '' THEN jsonb_build_array(jsonb_build_object('MaSP', payload->>'MaSP', 'SoLuongYeuCau', payload->'SoLuongYeuCau'))
      ELSE '[]'::jsonb
    END;

    IF v_ma_wo = '' OR jsonb_array_length(v_items_arr) = 0 THEN
      RETURN jsonb_build_object('success', false, 'message', 'Vui lòng nhập Mã WO và ít nhất 1 vật tư!');
    END IF;

    IF EXISTS (SELECT 1 FROM public.work_order WHERE UPPER(ma_wo) = v_ma_wo) THEN
      RETURN jsonb_build_object('success', false, 'message', 'Mã Work Order ' || v_ma_wo || ' đã tồn tại!');
    END IF;

    FOR v_item IN SELECT * FROM jsonb_array_elements(v_items_arr)
    LOOP
      v_ma_sp := UPPER(BTRIM(COALESCE(v_item->>'MaSP', '')));
      v_so_luong := COALESCE((v_item->>'SoLuongYeuCau')::integer, 0);
      IF v_ma_sp = '' OR v_so_luong <= 0 THEN
        RAISE EXCEPTION 'Vui lòng chọn đầy đủ vật tư và số lượng > 0 cho từng dòng!';
      END IF;

      SELECT ma_sp, ten_sp INTO v_sp FROM public.san_pham WHERE UPPER(ma_sp) = v_ma_sp LIMIT 1;
      INSERT INTO public.work_order (ma_wo, ma_sp, ten_sp, so_luong_yeu_cau, so_luong_da_phat, trang_thai, ngay_tao, ghi_chu)
      VALUES (
        v_ma_wo,
        COALESCE(v_sp.ma_sp, v_ma_sp),
        COALESCE(v_sp.ten_sp, v_ma_sp),
        v_so_luong,
        0,
        'Chưa cấp phát',
        v_now_vn,
        v_ghi_chu
      );
    END LOOP;

    RETURN jsonb_build_object('success', true, 'message', 'Tạo Lệnh Work Order ' || v_ma_wo || ' thành công!');
  END IF;

  IF v_action = 'them_item_work_order' THEN
    v_ma_wo := UPPER(BTRIM(COALESCE(payload->>'MaWO', '')));
    v_items_arr := CASE
      WHEN jsonb_typeof(payload->'Items') = 'array' THEN payload->'Items'
      ELSE '[]'::jsonb
    END;

    IF v_ma_wo = '' OR jsonb_array_length(v_items_arr) = 0 THEN
      RETURN jsonb_build_object('success', false, 'message', 'Vui lòng chọn Mã WO và ít nhất 1 vật tư cần thêm!');
    END IF;

    SELECT ngay_tao, ghi_chu INTO v_existing_ngay_tao, v_existing_ghi_chu
    FROM public.work_order WHERE UPPER(ma_wo) = v_ma_wo ORDER BY id ASC LIMIT 1;

    IF NOT FOUND THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy Work Order có mã: ' || v_ma_wo);
    END IF;

    FOR v_item IN SELECT * FROM jsonb_array_elements(v_items_arr)
    LOOP
      v_ma_sp := UPPER(BTRIM(COALESCE(v_item->>'MaSP', '')));
      v_so_luong := COALESCE((v_item->>'SoLuongYeuCau')::integer, 0);
      IF v_ma_sp = '' OR v_so_luong <= 0 THEN
        RETURN jsonb_build_object('success', false, 'message', 'Vui lòng chọn đầy đủ vật tư và số lượng > 0!');
      END IF;

      IF EXISTS (SELECT 1 FROM public.work_order WHERE UPPER(ma_wo) = v_ma_wo AND UPPER(ma_sp) = v_ma_sp) THEN
        RETURN jsonb_build_object('success', false, 'message', 'Vật tư [' || v_ma_sp || '] đã tồn tại trong lệnh ' || v_ma_wo || '!');
      END IF;

      SELECT ma_sp, ten_sp INTO v_sp FROM public.san_pham WHERE UPPER(ma_sp) = v_ma_sp LIMIT 1;
      INSERT INTO public.work_order (ma_wo, ma_sp, ten_sp, so_luong_yeu_cau, so_luong_da_phat, trang_thai, ngay_tao, ghi_chu)
      VALUES (
        v_ma_wo,
        COALESCE(v_sp.ma_sp, v_ma_sp),
        COALESCE(v_sp.ten_sp, v_ma_sp),
        v_so_luong,
        0,
        'Chưa cấp phát',
        COALESCE(v_existing_ngay_tao, v_now_vn),
        COALESCE(v_existing_ghi_chu, '')
      );
    END LOOP;

    RETURN jsonb_build_object('success', true, 'message', 'Đã thêm vật tư vào lệnh ' || v_ma_wo || '!');
  END IF;

  IF v_action = 'sua_so_luong_work_order' THEN
    IF v_user_role NOT IN ('ADMIN', 'THU_KHO') THEN
      RETURN jsonb_build_object('success', false, 'message', '⛔ Chỉ Quản trị viên (ADMIN) hoặc Thủ kho mới có quyền sửa vật tư / định mức WO!');
    END IF;

    v_ma_wo := UPPER(BTRIM(COALESCE(payload->>'MaWO', '')));
    v_ma_sp := UPPER(BTRIM(COALESCE(payload->>'MaSP', '')));
    v_ma_sp_moi := UPPER(BTRIM(COALESCE(NULLIF(payload->>'MaSPMoi', ''), v_ma_sp)));
    v_che_do_ton := LOWER(BTRIM(COALESCE(NULLIF(payload->>'cheDoTon', ''), 'chuyen')));
    v_nguoi := COALESCE(NULLIF(BTRIM(payload->>'NguoiThucHien'), ''), v_user_role);
    v_so_luong := COALESCE((payload->>'SoLuongYeuCau')::integer, 0);

    IF v_ma_wo = '' OR v_ma_sp = '' OR v_ma_sp_moi = '' OR v_so_luong <= 0 THEN
      RETURN jsonb_build_object('success', false, 'message', 'Mã WO, Mã vật tư hoặc Số lượng định mức mới không hợp lệ!');
    END IF;

    SELECT * INTO v_wo FROM public.work_order WHERE UPPER(ma_wo) = v_ma_wo AND UPPER(ma_sp) = v_ma_sp FOR UPDATE;
    IF NOT FOUND THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy vật tư [' || v_ma_sp || '] trong lệnh ' || v_ma_wo);
    END IF;

    -- Trường hợp 1: Giữ nguyên mã vật tư, chỉ sửa định mức
    IF v_ma_sp_moi = v_ma_sp THEN
      IF v_so_luong < v_wo.so_luong_da_phat THEN
        RETURN jsonb_build_object(
          'success', false,
          'message', 'Số lượng định mức mới (' || v_so_luong || ') không được nhỏ hơn số lượng đã phát (' || v_wo.so_luong_da_phat || ')!'
        );
      END IF;

      v_trang_thai_moi := CASE
        WHEN v_wo.so_luong_da_phat >= v_so_luong THEN 'Đã đủ'
        WHEN v_wo.so_luong_da_phat > 0 THEN 'Đang cấp phát'
        ELSE 'Chưa cấp phát'
      END;

      UPDATE public.work_order
      SET so_luong_yeu_cau = v_so_luong, trang_thai = v_trang_thai_moi
      WHERE id = v_wo.id;

      RETURN jsonb_build_object('success', true, 'message', 'Đã cập nhật định mức [' || v_ma_sp || '] trong lệnh ' || v_ma_wo || ' thành ' || v_so_luong || '!');
    END IF;

    -- Trường hợp 2: Đổi sang mã vật tư khác
    IF EXISTS (SELECT 1 FROM public.work_order WHERE UPPER(ma_wo) = v_ma_wo AND UPPER(ma_sp) = v_ma_sp_moi) THEN
      RETURN jsonb_build_object('success', false, 'message', 'Vật tư [' || v_ma_sp_moi || '] đã tồn tại trong lệnh ' || v_ma_wo || '!');
    END IF;

    -- Khóa 2 dòng vật tư theo thứ tự tăng dần để tránh deadlock khi đổi mã đồng thời
    IF COALESCE(v_wo.so_luong_da_phat, 0) > 0 AND v_che_do_ton IN ('chuyen', 'hoan_cu') THEN
      PERFORM 1 FROM public.san_pham
      WHERE UPPER(ma_sp) IN (v_ma_sp, v_ma_sp_moi)
      ORDER BY ma_sp ASC
      FOR UPDATE;
    END IF;

    SELECT * INTO v_sp_moi FROM public.san_pham WHERE UPPER(ma_sp) = v_ma_sp_moi LIMIT 1;
    IF NOT FOUND THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy vật tư mới [' || v_ma_sp_moi || '] trong kho!');
    END IF;

    v_da_phat_moi := 0;
    v_msg_hoan_tra := '';

    IF COALESCE(v_wo.so_luong_da_phat, 0) > 0 THEN
      IF v_che_do_ton = 'chuyen' THEN
        IF v_so_luong < v_wo.so_luong_da_phat THEN
          RETURN jsonb_build_object(
            'success', false,
            'message', 'Định mức mới (' || v_so_luong || ') không được nhỏ hơn số lượng đã phát (' || v_wo.so_luong_da_phat || ') khi giữ nguyên số đã phát!'
          );
        END IF;

        IF v_sp_moi.so_luong_ton < v_wo.so_luong_da_phat THEN
          RETURN jsonb_build_object(
            'success', false,
            'message', 'Tồn kho mã mới [' || v_sp_moi.ma_sp || '] không đủ để chuyển phát! Hiện còn: ' || v_sp_moi.so_luong_ton || ', cần: ' || v_wo.so_luong_da_phat
          );
        END IF;

        SELECT * INTO v_sp FROM public.san_pham WHERE UPPER(ma_sp) = v_ma_sp LIMIT 1;
        IF FOUND THEN
          UPDATE public.san_pham SET so_luong_ton = so_luong_ton + v_wo.so_luong_da_phat WHERE ma_sp = v_sp.ma_sp;
          v_ma_gd := 'HT-' || v_ma_gd_ts || '-' || UPPER(SUBSTR(MD5(RANDOM()::TEXT), 1, 3));
          INSERT INTO public.lich_su (ma_giao_dich, ngay_gio, loai_giao_dich, ma_sp, ten_sp, so_luong, ma_wo, nguoi_thuc_hien, hinh_anh, ghi_chu)
          VALUES (v_ma_gd, v_now_vn, 'Nhập kho', v_sp.ma_sp, v_sp.ten_sp, v_wo.so_luong_da_phat, v_ma_wo, v_nguoi, '', 'Hoàn trả tồn do đổi mã VT sang ' || v_sp_moi.ma_sp || ' (WO ' || v_ma_wo || ')');
        END IF;

        UPDATE public.san_pham SET so_luong_ton = so_luong_ton - v_wo.so_luong_da_phat WHERE ma_sp = v_sp_moi.ma_sp;
        v_ma_gd := 'DC-' || v_ma_gd_ts || '-' || UPPER(SUBSTR(MD5(RANDOM()::TEXT), 1, 3));
        INSERT INTO public.lich_su (ma_giao_dich, ngay_gio, loai_giao_dich, ma_sp, ten_sp, so_luong, ma_wo, nguoi_thuc_hien, hinh_anh, ghi_chu)
        VALUES (v_ma_gd, v_now_vn, 'Xuất kho', v_sp_moi.ma_sp, v_sp_moi.ten_sp, v_wo.so_luong_da_phat, v_ma_wo, v_nguoi, '', 'Điều chuyển phát từ mã ' || v_wo.ma_sp || ' (WO ' || v_ma_wo || ')');

        v_da_phat_moi := v_wo.so_luong_da_phat;
        v_msg_hoan_tra := ' (Đã hoàn +' || v_wo.so_luong_da_phat || ' mã cũ và trừ -' || v_wo.so_luong_da_phat || ' mã mới).';

      ELSIF v_che_do_ton = 'hoan_cu' THEN
        SELECT * INTO v_sp FROM public.san_pham WHERE UPPER(ma_sp) = v_ma_sp LIMIT 1;
        IF FOUND THEN
          UPDATE public.san_pham SET so_luong_ton = so_luong_ton + v_wo.so_luong_da_phat WHERE ma_sp = v_sp.ma_sp;
          v_ma_gd := 'HT-' || v_ma_gd_ts || '-' || UPPER(SUBSTR(MD5(RANDOM()::TEXT), 1, 3));
          INSERT INTO public.lich_su (ma_giao_dich, ngay_gio, loai_giao_dich, ma_sp, ten_sp, so_luong, ma_wo, nguoi_thuc_hien, hinh_anh, ghi_chu)
          VALUES (v_ma_gd, v_now_vn, 'Nhập kho', v_sp.ma_sp, v_sp.ten_sp, v_wo.so_luong_da_phat, v_ma_wo, v_nguoi, '', 'Hoàn trả tồn do đổi mã VT sang ' || v_sp_moi.ma_sp || ' (WO ' || v_ma_wo || ')');
        END IF;

        v_da_phat_moi := 0;
        v_msg_hoan_tra := ' (Đã hoàn +' || v_wo.so_luong_da_phat || ' mã cũ, mã mới đặt Đã phát = 0).';

      ELSE
        v_da_phat_moi := 0;
        v_msg_hoan_tra := ' (Không thay đổi tồn kho, mã mới đặt Đã phát = 0).';
      END IF;
    END IF;

    v_trang_thai_moi := CASE
      WHEN v_da_phat_moi >= v_so_luong THEN 'Đã đủ'
      WHEN v_da_phat_moi > 0 THEN 'Đang cấp phát'
      ELSE 'Chưa cấp phát'
    END;

    UPDATE public.work_order
    SET
      ma_sp = v_sp_moi.ma_sp,
      ten_sp = v_sp_moi.ten_sp,
      so_luong_yeu_cau = v_so_luong,
      so_luong_da_phat = v_da_phat_moi,
      trang_thai = v_trang_thai_moi
    WHERE id = v_wo.id;

    RETURN jsonb_build_object(
      'success', true,
      'message', 'Đã đổi [' || v_ma_sp || '] → [' || v_sp_moi.ma_sp || '] (định mức ' || v_so_luong || ') trong lệnh ' || v_ma_wo || '!' || v_msg_hoan_tra
    );
  END IF;

  IF v_action = 'xoa_item_work_order' THEN
    IF v_user_role NOT IN ('ADMIN', 'THU_KHO') THEN
      RETURN jsonb_build_object('success', false, 'message', '⛔ Chỉ Thủ kho hoặc Quản trị viên (ADMIN) mới có quyền xóa vật tư khỏi Work Order!');
    END IF;

    v_ma_wo := UPPER(BTRIM(COALESCE(payload->>'MaWO', '')));
    v_ma_sp := UPPER(BTRIM(COALESCE(payload->>'MaSP', '')));
    v_hoan_tra_ton := COALESCE((payload->>'hoanTraTon')::boolean, false);
    v_nguoi := COALESCE(NULLIF(BTRIM(payload->>'NguoiThucHien'), ''), v_user_role);
    v_tong_hoan_tra := 0;

    IF v_hoan_tra_ton THEN
      FOR v_wo IN
        SELECT * FROM public.work_order
        WHERE UPPER(ma_wo) = v_ma_wo AND UPPER(ma_sp) = v_ma_sp
        FOR UPDATE
      LOOP
        IF COALESCE(v_wo.so_luong_da_phat, 0) > 0 THEN
          SELECT * INTO v_sp FROM public.san_pham WHERE UPPER(ma_sp) = UPPER(v_wo.ma_sp) FOR UPDATE;
          IF FOUND THEN
            UPDATE public.san_pham
            SET so_luong_ton = so_luong_ton + v_wo.so_luong_da_phat
            WHERE ma_sp = v_sp.ma_sp;

            v_ma_gd := 'HT-' || v_ma_gd_ts || '-' || UPPER(SUBSTR(MD5(RANDOM()::TEXT), 1, 3));
            INSERT INTO public.lich_su (ma_giao_dich, ngay_gio, loai_giao_dich, ma_sp, ten_sp, so_luong, ma_wo, nguoi_thuc_hien, hinh_anh, ghi_chu)
            VALUES (
              v_ma_gd,
              v_now_vn,
              'Nhập kho',
              v_sp.ma_sp,
              v_sp.ten_sp,
              v_wo.so_luong_da_phat,
              v_ma_wo,
              v_nguoi,
              '',
              'Hoàn trả tồn do xóa vật tư khỏi WO ' || v_ma_wo
            );
            v_tong_hoan_tra := v_tong_hoan_tra + v_wo.so_luong_da_phat;
          END IF;
        END IF;
      END LOOP;
    END IF;

    DELETE FROM public.work_order WHERE UPPER(ma_wo) = v_ma_wo AND UPPER(ma_sp) = v_ma_sp;
    GET DIAGNOSTICS v_deleted_count = ROW_COUNT;

    IF v_deleted_count = 0 THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy vật tư [' || v_ma_sp || '] trong lệnh ' || v_ma_wo);
    END IF;

    SELECT COUNT(*) INTO v_remaining_count FROM public.work_order WHERE UPPER(ma_wo) = v_ma_wo;
    v_msg_hoan_tra := CASE
      WHEN v_hoan_tra_ton AND v_tong_hoan_tra > 0 THEN ' Đã hoàn trả +' || v_tong_hoan_tra || ' vào tồn kho.'
      WHEN v_hoan_tra_ton THEN ' (Chưa phát số lượng nào để hoàn trả).'
      ELSE ' (Không hoàn trả tồn kho).'
    END;

    RETURN jsonb_build_object(
      'success', true,
      'message', (CASE
        WHEN v_remaining_count > 0 THEN 'Đã xóa vật tư [' || v_ma_sp || '] khỏi lệnh ' || v_ma_wo || '!'
        ELSE 'Đã xóa vật tư cuối cùng [' || v_ma_sp || '] — lệnh ' || v_ma_wo || ' cũng đã được gỡ bỏ!'
      END) || v_msg_hoan_tra
    );
  END IF;

  IF v_action = 'xoa_work_order' THEN
    IF v_user_role NOT IN ('ADMIN', 'THU_KHO') THEN
      RETURN jsonb_build_object('success', false, 'message', '⛔ Chỉ Thủ kho hoặc Quản trị viên (ADMIN) mới có quyền xóa Work Order!');
    END IF;

    v_ma_wo := UPPER(BTRIM(COALESCE(payload->>'MaWO', '')));
    v_hoan_tra_ton := COALESCE((payload->>'hoanTraTon')::boolean, false);
    v_nguoi := COALESCE(NULLIF(BTRIM(payload->>'NguoiThucHien'), ''), v_user_role);
    v_tong_hoan_tra := 0;

    IF v_hoan_tra_ton THEN
      FOR v_wo IN
        SELECT * FROM public.work_order
        WHERE UPPER(ma_wo) = v_ma_wo
        FOR UPDATE
      LOOP
        IF COALESCE(v_wo.so_luong_da_phat, 0) > 0 THEN
          SELECT * INTO v_sp FROM public.san_pham WHERE UPPER(ma_sp) = UPPER(v_wo.ma_sp) FOR UPDATE;
          IF FOUND THEN
            UPDATE public.san_pham
            SET so_luong_ton = so_luong_ton + v_wo.so_luong_da_phat
            WHERE ma_sp = v_sp.ma_sp;

            v_ma_gd := 'HT-' || v_ma_gd_ts || '-' || UPPER(SUBSTR(MD5(RANDOM()::TEXT), 1, 3));
            INSERT INTO public.lich_su (ma_giao_dich, ngay_gio, loai_giao_dich, ma_sp, ten_sp, so_luong, ma_wo, nguoi_thuc_hien, hinh_anh, ghi_chu)
            VALUES (
              v_ma_gd,
              v_now_vn,
              'Nhập kho',
              v_sp.ma_sp,
              v_sp.ten_sp,
              v_wo.so_luong_da_phat,
              v_ma_wo,
              v_nguoi,
              '',
              'Hoàn trả tồn do xóa WO ' || v_ma_wo
            );
            v_tong_hoan_tra := v_tong_hoan_tra + v_wo.so_luong_da_phat;
          END IF;
        END IF;
      END LOOP;
    END IF;

    DELETE FROM public.work_order WHERE UPPER(ma_wo) = v_ma_wo;
    GET DIAGNOSTICS v_deleted_count = ROW_COUNT;

    IF v_deleted_count = 0 THEN
      RETURN jsonb_build_object('success', false, 'message', 'Không tìm thấy Work Order có mã: ' || v_ma_wo);
    END IF;

    v_msg_hoan_tra := CASE
      WHEN v_hoan_tra_ton AND v_tong_hoan_tra > 0 THEN ' Đã hoàn trả tổng +' || v_tong_hoan_tra || ' vào tồn kho.'
      WHEN v_hoan_tra_ton THEN ' (Chưa phát vật tư nào để hoàn trả).'
      ELSE ' (Không hoàn trả tồn kho).'
    END;

    RETURN jsonb_build_object('success', true, 'message', 'Đã xóa vĩnh viễn Work Order [' || v_ma_wo || ']!' || v_msg_hoan_tra);
  END IF;

  -- ==========================================================================
  -- ACTION 8: CHUYỂN TOÀN BỘ DỮ LIỆU TỪ GOOGLE SHEET SANG SUPABASE (1 CHẠM)
  -- ==========================================================================
  IF v_action = 'import_from_sheets' THEN
    IF v_user_role <> 'ADMIN' THEN
      RETURN jsonb_build_object('success', false, 'message', '⛔ Chỉ ADMIN mới được phép chạy chuyển dữ liệu hàng loạt!');
    END IF;

    -- 8.1. Đồng bộ Vật tư (SanPham)
    IF jsonb_typeof(payload->'sanPham') = 'array' THEN
      FOR v_item IN SELECT * FROM jsonb_array_elements(payload->'sanPham')
      LOOP
        v_ma_sp := BTRIM(COALESCE(v_item->>'MaSP', ''));
        IF v_ma_sp <> '' THEN
          INSERT INTO public.san_pham (ma_sp, ten_sp, danh_muc, don_vi_tinh, so_luong_ton, ton_toi_thieu, hinh_anh, ghi_chu)
          VALUES (
            v_ma_sp,
            COALESCE(v_item->>'TenSP', v_ma_sp),
            COALESCE(NULLIF(v_item->>'DanhMuc', ''), 'Thùng (Box)'),
            COALESCE(NULLIF(v_item->>'DonViTinh', ''), 'Cái'),
            COALESCE((v_item->>'SoLuongTon')::integer, 0),
            COALESCE((v_item->>'TonToiThieu')::integer, 5),
            COALESCE(v_item->>'HinhAnh', ''),
            COALESCE(v_item->>'GhiChu', '')
          )
          ON CONFLICT (ma_sp) DO UPDATE SET
            ten_sp = EXCLUDED.ten_sp,
            danh_muc = EXCLUDED.danh_muc,
            don_vi_tinh = EXCLUDED.don_vi_tinh,
            so_luong_ton = EXCLUDED.so_luong_ton,
            ton_toi_thieu = EXCLUDED.ton_toi_thieu,
            hinh_anh = EXCLUDED.hinh_anh,
            ghi_chu = EXCLUDED.ghi_chu;
        END IF;
      END LOOP;
    END IF;

    -- 8.2. Đồng bộ Work Order (cả dạng grouped có items lẫn dạng phẳng)
    IF jsonb_typeof(payload->'workOrders') = 'array' THEN
      FOR v_wo_entry IN SELECT * FROM jsonb_array_elements(payload->'workOrders')
      LOOP
        v_ma_wo := UPPER(BTRIM(COALESCE(v_wo_entry->>'MaWO', '')));
        IF v_ma_wo <> '' THEN
          IF jsonb_typeof(v_wo_entry->'items') = 'array' THEN
            FOR v_item IN SELECT * FROM jsonb_array_elements(v_wo_entry->'items')
            LOOP
              v_ma_sp := BTRIM(COALESCE(v_item->>'MaSP', ''));
              IF v_ma_sp <> '' THEN
                INSERT INTO public.work_order (ma_wo, ma_sp, ten_sp, so_luong_yeu_cau, so_luong_da_phat, trang_thai, ngay_tao, ghi_chu)
                VALUES (
                  v_ma_wo,
                  v_ma_sp,
                  COALESCE(v_item->>'TenSP', v_ma_sp),
                  COALESCE((v_item->>'SoLuongYeuCau')::integer, 0),
                  COALESCE((v_item->>'SoLuongDaPhat')::integer, 0),
                  COALESCE(NULLIF(v_item->>'TrangThai', ''), 'Chưa cấp phát'),
                  COALESCE(v_wo_entry->>'NgayTao', v_now_vn),
                  COALESCE(v_wo_entry->>'GhiChu', '')
                )
                ON CONFLICT (ma_wo, ma_sp) DO UPDATE SET
                  ten_sp = EXCLUDED.ten_sp,
                  so_luong_yeu_cau = EXCLUDED.so_luong_yeu_cau,
                  so_luong_da_phat = EXCLUDED.so_luong_da_phat,
                  trang_thai = EXCLUDED.trang_thai,
                  ngay_tao = EXCLUDED.ngay_tao,
                  ghi_chu = EXCLUDED.ghi_chu;
              END IF;
            END LOOP;
          ELSE
            v_ma_sp := BTRIM(COALESCE(v_wo_entry->>'MaSP', ''));
            IF v_ma_sp <> '' THEN
              INSERT INTO public.work_order (ma_wo, ma_sp, ten_sp, so_luong_yeu_cau, so_luong_da_phat, trang_thai, ngay_tao, ghi_chu)
              VALUES (
                v_ma_wo,
                v_ma_sp,
                COALESCE(v_wo_entry->>'TenSP', v_ma_sp),
                COALESCE((v_wo_entry->>'SoLuongYeuCau')::integer, 0),
                COALESCE((v_wo_entry->>'SoLuongDaPhat')::integer, 0),
                COALESCE(NULLIF(v_wo_entry->>'TrangThai', ''), 'Chưa cấp phát'),
                COALESCE(v_wo_entry->>'NgayTao', v_now_vn),
                COALESCE(v_wo_entry->>'GhiChu', '')
              )
              ON CONFLICT (ma_wo, ma_sp) DO UPDATE SET
                ten_sp = EXCLUDED.ten_sp,
                so_luong_yeu_cau = EXCLUDED.so_luong_yeu_cau,
                so_luong_da_phat = EXCLUDED.so_luong_da_phat,
                trang_thai = EXCLUDED.trang_thai;
            END IF;
          END IF;
        END IF;
      END LOOP;
    END IF;

    -- 8.3. Đồng bộ Lịch sử giao dịch (chèn từ cũ tới mới để giữ đúng thứ tự id)
    IF jsonb_typeof(payload->'lichSu') = 'array' THEN
      FOR v_item IN SELECT * FROM jsonb_array_elements(payload->'lichSu')
      LOOP
        v_ma_sp := BTRIM(COALESCE(v_item->>'MaSP', ''));
        IF v_ma_sp <> '' THEN
          INSERT INTO public.lich_su (ma_giao_dich, ngay_gio, loai_giao_dich, ma_sp, ten_sp, so_luong, ma_wo, nguoi_thuc_hien, hinh_anh, ghi_chu)
          VALUES (
            COALESCE(NULLIF(v_item->>'MaGiaoDich', ''), 'GD-' || UPPER(SUBSTR(MD5(RANDOM()::TEXT), 1, 6))),
            COALESCE(NULLIF(v_item->>'NgayGio', ''), v_now_vn),
            COALESCE(NULLIF(v_item->>'LoaiGiaoDich', ''), 'Xuất kho'),
            v_ma_sp,
            COALESCE(v_item->>'TenSP', ''),
            COALESCE((v_item->>'SoLuong')::integer, 0),
            COALESCE(v_item->>'MaWO', ''),
            COALESCE(v_item->>'NguoiThucHien', ''),
            COALESCE(v_item->>'HinhAnh', ''),
            COALESCE(v_item->>'GhiChu', '')
          )
          ON CONFLICT (ma_giao_dich, ma_sp, ngay_gio) DO NOTHING;
        END IF;
      END LOOP;
    END IF;

    -- 8.4. Đồng bộ Tài khoản người dùng (không ghi đè mật khẩu nếu tài khoản đã tồn tại)
    IF jsonb_typeof(payload->'users') = 'array' THEN
      FOR v_item IN SELECT * FROM jsonb_array_elements(payload->'users')
      LOOP
        v_username := LOWER(BTRIM(COALESCE(v_item->>'TenDangNhap', '')));
        IF v_username <> '' THEN
          INSERT INTO public.nguoi_dung (ten_dang_nhap, mat_khau, ho_ten, vai_tro, trang_thai, ghi_chu)
          VALUES (
            v_username,
            COALESCE(NULLIF(v_item->>'MatKhau', ''), '123456'),
            COALESCE(NULLIF(v_item->>'HoTen', ''), v_username),
            UPPER(COALESCE(NULLIF(v_item->>'VaiTro', ''), 'NHAN_VIEN')),
            COALESCE(NULLIF(v_item->>'TrangThai', ''), 'HoatDong'),
            'Chuyển từ Google Sheet'
          )
          ON CONFLICT (ten_dang_nhap) DO UPDATE SET
            ho_ten = EXCLUDED.ho_ten,
            vai_tro = EXCLUDED.vai_tro,
            trang_thai = EXCLUDED.trang_thai;
        END IF;
      END LOOP;
    END IF;

    RETURN jsonb_build_object('success', true, 'message', 'Đã chuyển toàn bộ dữ liệu từ Google Sheet sang Supabase thành công!');
  END IF;

  RETURN jsonb_build_object('success', false, 'message', 'Action không hợp lệ: ' || v_action);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'message', SQLERRM);
END;
$$;

GRANT EXECUTE ON FUNCTION public.smartkho_api(jsonb) TO anon, authenticated;
