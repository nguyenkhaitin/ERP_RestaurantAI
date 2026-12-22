-- ============================================================
-- ERP RestaurantAI - PostgreSQL Schema & Seed Data
-- Khớp với toàn bộ truy vấn trong backend/main.py và backend/routers/chat.py
-- ============================================================

-- 1. Chi nhánh & Nhân sự
CREATE TABLE IF NOT EXISTS chi_nhanh (
    id SERIAL PRIMARY KEY,
    ten_chi_nhanh VARCHAR(255) NOT NULL,
    dia_chi VARCHAR(500) NOT NULL DEFAULT '',
    quan_ly_id INTEGER
);

CREATE TABLE IF NOT EXISTS nhan_vien (
    id SERIAL PRIMARY KEY,
    ho_ten VARCHAR(255) NOT NULL,
    chuc_vu VARCHAR(100) NOT NULL,
    so_dien_thoai VARCHAR(50) NOT NULL,
    trang_thai VARCHAR(50) NOT NULL DEFAULT 'Đang làm',
    avatar VARCHAR(10),
    chi_nhanh_id INTEGER REFERENCES chi_nhanh(id) ON DELETE SET NULL
);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'fk_chi_nhanh_quan_ly'
    ) THEN
        ALTER TABLE chi_nhanh
            ADD CONSTRAINT fk_chi_nhanh_quan_ly
            FOREIGN KEY (quan_ly_id) REFERENCES nhan_vien(id) ON DELETE SET NULL;
    END IF;
END $$;

CREATE TABLE IF NOT EXISTS cau_hinh_ca (
    id SERIAL PRIMARY KEY,
    ten_ca VARCHAR(100) NOT NULL,
    gio_bat_dau TIME NOT NULL,
    gio_ket_thuc TIME NOT NULL,
    so_luong_max INTEGER NOT NULL DEFAULT 10
);

CREATE TABLE IF NOT EXISTS lich_lam_viec (
    id SERIAL PRIMARY KEY,
    nhan_vien_id INTEGER NOT NULL REFERENCES nhan_vien(id) ON DELETE CASCADE,
    ca_lam_id INTEGER NOT NULL REFERENCES cau_hinh_ca(id) ON DELETE RESTRICT,
    ngay_lam DATE NOT NULL,
    chi_nhanh_id INTEGER REFERENCES chi_nhanh(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS cham_cong (
    id SERIAL PRIMARY KEY,
    nhan_vien_id INTEGER NOT NULL REFERENCES nhan_vien(id) ON DELETE CASCADE,
    ngay DATE NOT NULL,
    gio_vao TIME,
    gio_ra TIME,
    trang_thai_checkin VARCHAR(50) DEFAULT 'Đúng giờ'
);

CREATE TABLE IF NOT EXISTS cau_hinh_luong (
    id SERIAL PRIMARY KEY,
    role VARCHAR(100) NOT NULL,
    nhan_vien_id INTEGER REFERENCES nhan_vien(id) ON DELETE CASCADE,
    loai_luong VARCHAR(50) NOT NULL,
    muc_luong NUMERIC(15, 2) NOT NULL DEFAULT 0
);

-- 2. Khu vực & Bàn ăn
CREATE TABLE IF NOT EXISTS khu_vuc (
    id SERIAL PRIMARY KEY,
    ten_khu_vuc VARCHAR(255) NOT NULL,
    ma_tien_to VARCHAR(20) NOT NULL,
    mo_ta TEXT DEFAULT '',
    tang_so INTEGER NOT NULL DEFAULT 1,
    display_order INTEGER NOT NULL DEFAULT 0,
    kich_hoat BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS ban_an (
    id SERIAL PRIMARY KEY,
    khu_vuc_id INTEGER NOT NULL REFERENCES khu_vuc(id) ON DELETE RESTRICT,
    so_ban INTEGER NOT NULL,
    ten_ban VARCHAR(50) NOT NULL,
    hinh_dang VARCHAR(50) NOT NULL DEFAULT 'square',
    so_cho_ngoi INTEGER NOT NULL DEFAULT 4,
    loai_ban VARCHAR(50) NOT NULL DEFAULT 'single',
    vi_tri_x INTEGER NOT NULL DEFAULT 0,
    vi_tri_y INTEGER NOT NULL DEFAULT 0,
    kich_hoat BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS trang_thai_ban (
    id SERIAL PRIMARY KEY,
    ban_id INTEGER NOT NULL UNIQUE REFERENCES ban_an(id) ON DELETE CASCADE,
    trang_thai VARCHAR(50) NOT NULL DEFAULT 'empty',
    so_khach_pos INTEGER NOT NULL DEFAULT 0,
    so_khach_ai INTEGER NOT NULL DEFAULT 0,
    la_sai_lech BOOLEAN NOT NULL DEFAULT FALSE,
    chenh_lech INTEGER NOT NULL DEFAULT 0,
    la_ban_ma BOOLEAN NOT NULL DEFAULT FALSE,
    gio_check_in TIMESTAMP,
    gio_check_out TIMESTAMP,
    hoa_don_hien_tai INTEGER,
    lan_cap_nhat_ai_cuoi TIMESTAMP,
    ly_do_override TEXT,
    override_boi VARCHAR(100),
    thoi_gian_override TIMESTAMP,
    ngay_cap_nhat TIMESTAMP DEFAULT NOW()
);

-- Trigger tự động tạo bản ghi trang_thai_ban khi thêm bàn mới
CREATE OR REPLACE FUNCTION fn_tao_trang_thai_ban()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO trang_thai_ban (ban_id, trang_thai)
    VALUES (NEW.id, 'empty')
    ON CONFLICT (ban_id) DO NOTHING;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_tao_trang_thai_ban ON ban_an;
CREATE TRIGGER trg_tao_trang_thai_ban
AFTER INSERT ON ban_an
FOR EACH ROW
EXECUTE FUNCTION fn_tao_trang_thai_ban();

-- 3. Thực đơn
CREATE TABLE IF NOT EXISTS loai_thuc_don (
    id SERIAL PRIMARY KEY,
    ten_loai VARCHAR(255) NOT NULL,
    thu_tu_hien_thi INTEGER NOT NULL DEFAULT 0,
    kich_hoat BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS thuc_don (
    id SERIAL PRIMARY KEY,
    ten_mon VARCHAR(255) NOT NULL,
    gia NUMERIC(15, 2) NOT NULL DEFAULT 0,
    mo_ta TEXT DEFAULT '',
    danh_muc_id INTEGER REFERENCES loai_thuc_don(id) ON DELETE SET NULL,
    loai_thuc_don_id INTEGER REFERENCES loai_thuc_don(id) ON DELETE SET NULL,
    hinh_anh TEXT DEFAULT '',
    con_hang BOOLEAN NOT NULL DEFAULT TRUE
);

-- 4. Hóa đơn & Đặt bàn
CREATE TABLE IF NOT EXISTS hoa_don (
    id SERIAL PRIMARY KEY,
    ban_id INTEGER NOT NULL REFERENCES ban_an(id) ON DELETE RESTRICT,
    ma_hoa_don VARCHAR(100) NOT NULL UNIQUE,
    so_khach INTEGER NOT NULL DEFAULT 0,
    tam_tinh NUMERIC(15, 2) NOT NULL DEFAULT 0,
    phan_tram_vat NUMERIC(5, 2) NOT NULL DEFAULT 8,
    tien_vat NUMERIC(15, 2) NOT NULL DEFAULT 0,
    tong_tien NUMERIC(15, 2) NOT NULL DEFAULT 0,
    phan_tram_giam_gia NUMERIC(5, 2) NOT NULL DEFAULT 0,
    tien_giam_gia NUMERIC(15, 2) NOT NULL DEFAULT 0,
    tong_cuoi NUMERIC(15, 2) NOT NULL DEFAULT 0,
    trang_thai VARCHAR(50) NOT NULL DEFAULT 'open',
    phuong_thuc_thanh_toan VARCHAR(50),
    tao_boi VARCHAR(100) DEFAULT 'POS',
    nguoi_tao VARCHAR(100) DEFAULT 'POS',
    ngay_tao TIMESTAMP NOT NULL DEFAULT NOW(),
    thoi_gian_thanh_toan TIMESTAMP
);

CREATE TABLE IF NOT EXISTS chi_tiet_hoa_don (
    id SERIAL PRIMARY KEY,
    hoa_don_id INTEGER NOT NULL REFERENCES hoa_don(id) ON DELETE CASCADE,
    mon_id INTEGER REFERENCES thuc_don(id) ON DELETE SET NULL,
    so_luong INTEGER NOT NULL DEFAULT 1,
    don_gia NUMERIC(15, 2) NOT NULL DEFAULT 0,
    thanh_tien NUMERIC(15, 2) NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS dat_ban (
    id SERIAL PRIMARY KEY,
    ban_id INTEGER NOT NULL REFERENCES ban_an(id) ON DELETE CASCADE,
    ten_khach_hang VARCHAR(255) NOT NULL,
    sdt_khach_hang VARCHAR(50) NOT NULL,
    ngay_dat DATE NOT NULL,
    gio_dat TIME NOT NULL,
    so_khach INTEGER NOT NULL DEFAULT 2,
    ghi_chu TEXT DEFAULT '',
    trang_thai VARCHAR(50) NOT NULL DEFAULT 'confirmed',
    ngay_tao TIMESTAMP NOT NULL DEFAULT NOW()
);

-- ============================================================
-- SEED DATA (Dữ liệu mẫu để đăng nhập & test toàn bộ module)
-- ============================================================

INSERT INTO chi_nhanh (id, ten_chi_nhanh, dia_chi) VALUES
    (1, 'Chi nhánh Quận 1', '123 Nguyễn Huệ, Quận 1, TP.HCM'),
    (2, 'Chi nhánh Quận 3', '456 Võ Văn Tần, Quận 3, TP.HCM')
ON CONFLICT (id) DO NOTHING;

INSERT INTO nhan_vien (id, ho_ten, chuc_vu, so_dien_thoai, trang_thai, avatar, chi_nhanh_id) VALUES
    (1, 'Nguyễn Văn An',   'QuanLy',    '0901234567', 'Đang làm', 'NA', 1),
    (2, 'Trần Thị Bình',   'NhanVien',  '0901234568', 'Đang làm', 'TB', 1),
    (3, 'Lê Minh Cường',   'Bếp',       '0901234569', 'Đang làm', 'LC', 1),
    (4, 'Phạm Thu Dung',   'Phục vụ',   '0901234570', 'Đang làm', 'PD', 1),
    (5, 'Hoàng Văn Em',    'Quản lý',   '0901234571', 'Đang làm', 'HE', 2),
    (6, 'Đặng Thị Phương', 'Thu ngân',  '0901234572', 'Đang làm', 'DP', 2),
    (7, 'Quản Lý Chính',   'QuanLy',    '0931021475', 'Đang làm', 'QL', 1)
ON CONFLICT (id) DO NOTHING;

UPDATE chi_nhanh SET quan_ly_id = 1 WHERE id = 1 AND quan_ly_id IS NULL;
UPDATE chi_nhanh SET quan_ly_id = 5 WHERE id = 2 AND quan_ly_id IS NULL;

INSERT INTO cau_hinh_ca (id, ten_ca, gio_bat_dau, gio_ket_thuc, so_luong_max) VALUES
    (1, 'Ca sáng',  '08:00', '14:00', 8),
    (2, 'Ca chiều', '14:00', '20:00', 8),
    (3, 'Ca tối',   '17:00', '23:00', 10)
ON CONFLICT (id) DO NOTHING;

INSERT INTO lich_lam_viec (nhan_vien_id, ca_lam_id, ngay_lam, chi_nhanh_id) VALUES
    (1, 1, CURRENT_DATE, 1),
    (2, 1, CURRENT_DATE, 1),
    (3, 2, CURRENT_DATE, 1),
    (4, 3, CURRENT_DATE, 1),
    (5, 1, CURRENT_DATE, 2),
    (6, 2, CURRENT_DATE, 2);

INSERT INTO cham_cong (nhan_vien_id, ngay, gio_vao, gio_ra, trang_thai_checkin) VALUES
    (1, CURRENT_DATE, '07:55', '14:00', 'Đúng giờ'),
    (2, CURRENT_DATE, '08:05', '14:00', 'Trễ'),
    (3, CURRENT_DATE, '13:55', '20:00', 'Đúng giờ'),
    (4, CURRENT_DATE, '16:58', '23:00', 'Đúng giờ'),
    (5, CURRENT_DATE, '08:00', '14:00', 'Đúng giờ'),
    (6, CURRENT_DATE, '14:02', '20:00', 'Đúng giờ');

INSERT INTO cau_hinh_luong (role, nhan_vien_id, loai_luong, muc_luong) VALUES
    ('QuanLy',   NULL, 'THEO_THANG', 18000000),
    ('Quản lý',  NULL, 'THEO_THANG', 18000000),
    ('NhanVien', NULL, 'THEO_GIO',   30000),
    ('Phục vụ',  NULL, 'THEO_GIO',   28000),
    ('Bếp',      NULL, 'THEO_THANG', 12000000),
    ('Thu ngân', NULL, 'THEO_GIO',   32000);

INSERT INTO khu_vuc (id, ten_khu_vuc, ma_tien_to, mo_ta, tang_so, display_order, kich_hoat) VALUES
    (1, 'Sảnh Chính', 'A', 'Khu vực tầng trệt',       1, 0, TRUE),
    (2, 'Phòng VIP',  'V', 'Phòng riêng máy lạnh',    2, 1, TRUE),
    (3, 'Sân Vườn',   'G', 'Không gian ngoài trời',   1, 2, TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO ban_an (id, khu_vuc_id, so_ban, ten_ban, hinh_dang, so_cho_ngoi, loai_ban, vi_tri_x, vi_tri_y, kich_hoat) VALUES
    (1, 1, 1, 'A-01', 'square', 4,  'single', 40,  40,  TRUE),
    (2, 1, 2, 'A-02', 'square', 4,  'single', 180, 40,  TRUE),
    (3, 1, 3, 'A-03', 'round',  6,  'single', 320, 40,  TRUE),
    (4, 1, 4, 'A-04', 'square', 4,  'single', 40,  180, TRUE),
    (5, 2, 1, 'V-01', 'round',  8,  'vip',    40,  40,  TRUE),
    (6, 2, 2, 'V-02', 'round',  10, 'vip',    200, 40,  TRUE),
    (7, 3, 1, 'G-01', 'square', 4,  'single', 40,  40,  TRUE),
    (8, 3, 2, 'G-02', 'square', 4,  'single', 180, 40,  TRUE),
    (9, 3, 3, 'G-03', 'round',  6,  'single', 320, 40,  TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO loai_thuc_don (id, ten_loai, thu_tu_hien_thi, kich_hoat) VALUES
    (1, 'Món chính',   0, TRUE),
    (2, 'Khai vị',     1, TRUE),
    (3, 'Đồ uống',     2, TRUE),
    (4, 'Tráng miệng', 3, TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO thuc_don (id, ten_mon, gia, mo_ta, danh_muc_id, loai_thuc_don_id, hinh_anh, con_hang) VALUES
    (1,  'Lẩu Thái Hải Sản',       280000, 'Nước dùng chua cay đặc trưng', 1, 1, '', TRUE),
    (2,  'Bò Wagyu Nướng',         450000, 'Bò Wagyu nướng đá nóng',       1, 1, '', TRUE),
    (3,  'Cơm Chiên Dương Châu',    85000, 'Cơm chiên hải sản thập cẩm',   1, 1, '', TRUE),
    (4,  'Phở Bò Tái Lăn',          75000, 'Phở bò truyền thống',          1, 1, '', TRUE),
    (5,  'Gỏi Ngó Sen Tôm Thịt',    95000, 'Khai vị chua ngọt giòn',       2, 2, '', TRUE),
    (6,  'Chả Giò Hải Sản',         80000, 'Chiên giòn vàng rụm',          2, 2, '', TRUE),
    (7,  'Trà Đào Cam Sả',          45000, 'Đồ uống giải nhiệt',           3, 3, '', TRUE),
    (8,  'Bia Tiger Bạc',           35000, 'Lon 330ml ướp lạnh',           3, 3, '', TRUE),
    (9,  'Nước Suối Aquafina',      15000, 'Chai 500ml',                   3, 3, '', TRUE),
    (10, 'Panna Cotta Dâu',         55000, 'Tráng miệng kiểu Ý',           4, 4, '', TRUE)
ON CONFLICT (id) DO NOTHING;

-- Mẫu 1 hóa đơn đang mở cho bàn A-01 (id = 1)
INSERT INTO hoa_don (id, ban_id, ma_hoa_don, so_khach, tam_tinh, phan_tram_vat, tien_vat, tong_tien, trang_thai, tao_boi, nguoi_tao, ngay_tao)
VALUES (1, 1, 'HD-DEMO-0001', 4, 370000, 8, 29600, 399600, 'open', 'POS', 'POS', NOW() - INTERVAL '35 minutes')
ON CONFLICT (id) DO NOTHING;

INSERT INTO chi_tiet_hoa_don (hoa_don_id, mon_id, so_luong, don_gia, thanh_tien) VALUES
    (1, 1, 1, 280000, 280000),
    (1, 7, 2, 45000,   90000);

UPDATE trang_thai_ban SET
    trang_thai = 'occupied',
    so_khach_pos = 4,
    so_khach_ai = 4,
    gio_check_in = NOW() - INTERVAL '35 minutes',
    hoa_don_hien_tai = 1,
    ngay_cap_nhat = NOW()
WHERE ban_id = 1;

-- Mẫu 1 đặt bàn cho bàn A-02 (id = 2)
INSERT INTO dat_ban (ban_id, ten_khach_hang, sdt_khach_hang, ngay_dat, gio_dat, so_khach, ghi_chu, trang_thai)
VALUES (2, 'Nguyễn Minh Tuấn', '0912345678', CURRENT_DATE, '19:00', 4, 'Gần cửa sổ', 'confirmed');

UPDATE trang_thai_ban SET trang_thai = 'reserved', ngay_cap_nhat = NOW() WHERE ban_id = 2;

-- Đồng bộ sequences sau khi insert kèm id cố định
SELECT setval(pg_get_serial_sequence('chi_nhanh', 'id'),      COALESCE((SELECT MAX(id) FROM chi_nhanh), 1));
SELECT setval(pg_get_serial_sequence('nhan_vien', 'id'),      COALESCE((SELECT MAX(id) FROM nhan_vien), 1));
SELECT setval(pg_get_serial_sequence('cau_hinh_ca', 'id'),    COALESCE((SELECT MAX(id) FROM cau_hinh_ca), 1));
SELECT setval(pg_get_serial_sequence('khu_vuc', 'id'),        COALESCE((SELECT MAX(id) FROM khu_vuc), 1));
SELECT setval(pg_get_serial_sequence('ban_an', 'id'),         COALESCE((SELECT MAX(id) FROM ban_an), 1));
SELECT setval(pg_get_serial_sequence('loai_thuc_don', 'id'),  COALESCE((SELECT MAX(id) FROM loai_thuc_don), 1));
SELECT setval(pg_get_serial_sequence('thuc_don', 'id'),       COALESCE((SELECT MAX(id) FROM thuc_don), 1));
SELECT setval(pg_get_serial_sequence('hoa_don', 'id'),        COALESCE((SELECT MAX(id) FROM hoa_don), 1));
