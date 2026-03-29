# Tài liệu thiết kế hệ thống HR SaaS trên AWS

## 1. Tổng quan dự án

Đây là hệ thống **quản lý nhân sự (HR) trên điện thoại/website** theo mô hình **SaaS (Software as a Service)**, phục vụ nhiều công ty khác nhau trên cùng một nền tảng.

Người dùng cuối là **nhân viên** của các công ty.  
Mỗi công ty có thể có **admin** hoặc **manager** để quản lý nhân viên, phòng ban, chấm công, và theo dõi lịch sử.

Hệ thống bao gồm các module chính:

- **Module chấm công** (Phase 1): chấm công bằng khuôn mặt + GPS
- **Module quản lý nhân sự** (Phase 2): hồ sơ nhân viên, phòng ban, hợp đồng, nghỉ phép
- **Module báo cáo** (Phase 3): báo cáo công, lương, KPI

Hệ thống hoạt động theo mô hình **multi-tenant SaaS** — nhiều công ty dùng chung nền tảng nhưng dữ liệu tách biệt hoàn toàn theo `companyId`.

---

## 2. Mục tiêu nghiệp vụ

### 2.1. Module chấm công (Phase 1)
- Nhân viên chấm công bằng khuôn mặt (Face Recognition) + GPS
- Hệ thống xác minh tự động, trường hợp không chắc chắn chuyển sang duyệt thủ công
- Admin/Manager duyệt các lượt chấm công pending

### 2.2. Module quản lý nhân sự (Phase 2)
- Quản lý hồ sơ nhân viên: thông tin cá nhân, hợp đồng, chức vụ
- Quản lý phòng ban (department): tạo, sửa, xóa phòng ban; gán nhân viên vào phòng ban
- Quản lý nghỉ phép: đăng ký, duyệt, theo dõi số ngày phép còn lại
- Quản lý ca làm việc: cấu hình ca, gán ca cho nhân viên/phòng ban

### 2.3. Bài toán quản trị người dùng công ty
- Công ty là tenant trong hệ thống SaaS
- Admin/manager công ty có thể tạo và quản lý tài khoản nhân viên
- Nhân viên thuộc về một **phòng ban (department)** cụ thể
- Manager chỉ quản lý nhân viên trong phòng ban của mình

### 2.4. Bài toán vận hành SaaS nhiều công ty
- Nhiều công ty sử dụng cùng một nền tảng
- Mỗi công ty có dữ liệu riêng, tách biệt theo `companyId`
- Nhân viên công ty A không được truy cập dữ liệu công ty B
- Admin công ty A chỉ quản lý nhân sự công ty A

---

## 3. Kiến trúc tổng thể đề xuất

### 3.1. Mobile App
Dùng cho nhân viên để:
- đăng nhập
- chấm công (chụp ảnh selfie + GPS)
- xem lịch sử chấm công
- đăng ký nghỉ phép
- xem thông tin hồ sơ cá nhân
- nhận thông báo

Có thể triển khai bằng: Flutter, React Native, native Android/iOS

### 3.2. Admin Web Portal
Dùng cho admin/manager công ty để:
- quản lý nhân viên (tạo, sửa, khóa tài khoản)
- quản lý phòng ban
- cấu hình vị trí chấm công (geofence)
- xem và duyệt chấm công
- duyệt đơn nghỉ phép
- xem báo cáo nhân sự

### 3.3. Backend/API
- API Gateway + Lambda (serverless)
- Xác thực JWT từ Cognito
- Phân quyền theo `companyId`, `departmentId`, `role`
- Gọi Rekognition, Location Service, SNS

### 3.4. Storage và Database
- **Amazon S3**: lưu ảnh khuôn mặt, ảnh chấm công, tài liệu nhân sự
- **Aurora PostgreSQL Serverless v2**: dữ liệu nghiệp vụ HR

### 3.5. AI và Location
- **Amazon Rekognition**: nhận diện khuôn mặt
- **Amazon Rekognition Face Liveness**: chống gian lận
- **Amazon Location Service**: geofence kiểm tra GPS

### 3.6. Authentication và User Management
- **Amazon Cognito User Pools**: quản lý đăng nhập, token, user lifecycle
- Custom attributes: `companyId`, `departmentId`, `role`

---

## 4. Các dịch vụ AWS sử dụng và vai trò

## 4.1. Amazon Cognito

### Mục đích
Quản lý tài khoản đăng nhập cho toàn bộ người dùng nền tảng HR SaaS.

### Cách dùng Cognito trong dự án
- Tạo **1 Cognito User Pool chung** cho toàn bộ nền tảng SaaS
- Custom attributes:
  - `custom:companyId` — định danh tenant (công ty)
  - `custom:departmentId` — định danh phòng ban của nhân viên
  - `custom:role` — vai trò người dùng
- Cognito Groups biểu diễn role:
  - `SUPER_ADMIN`
  - `COMPANY_ADMIN`
  - `MANAGER`
  - `EMPLOYEE`

### Lưu ý về departmentId
- `departmentId` lưu trong Cognito custom attribute để backend có thể đọc từ JWT token
- Backend dùng `departmentId` để phân quyền: Manager chỉ xem/duyệt nhân viên trong phòng ban của mình
- Khi nhân viên chuyển phòng ban, backend cập nhật cả DB lẫn Cognito attribute

### Flow tài khoản
1. Company admin tạo user nhân viên, gán `companyId` + `departmentId`
2. Backend gọi `AdminCreateUser` + `AdminAddUserToGroup`
3. Nhân viên nhận mật khẩu tạm, đăng nhập lần đầu đổi mật khẩu

---

## 4.2. Amazon S3

### Mục đích
Lưu trữ:
- ảnh khuôn mặt đăng ký
- ảnh selfie chấm công
- tài liệu nhân sự (hợp đồng, CMND scan, v.v.)

### Cấu trúc thư mục
```
companies/{companyId}/
  employees/{employeeId}/
    registration/          ← ảnh đăng ký khuôn mặt
    documents/             ← tài liệu nhân sự
  attendance/{employeeId}/{yyyy}/{mm}/{dd}/   ← ảnh selfie chấm công
  departments/{departmentId}/                ← tài liệu phòng ban
```

---

## 4.3. Amazon Rekognition
(Giữ nguyên như thiết kế Phase 1 — xem spec `hr-saas-infrastructure`)

---

## 4.4. Amazon Rekognition Face Liveness
(Giữ nguyên như thiết kế Phase 1)

---

## 4.5. Amazon Location Service
(Giữ nguyên như thiết kế Phase 1)

---

## 4.6. API Gateway + Lambda
(Giữ nguyên như thiết kế Phase 1, mở rộng thêm các API HR)

### Các API bổ sung cho HR module
```
# Department management
POST   /departments
GET    /departments
PUT    /departments/{id}
DELETE /departments/{id}
POST   /departments/{id}/members      ← gán nhân viên vào phòng ban

# Employee HR profile
GET    /employees/{id}/profile
PUT    /employees/{id}/profile
POST   /employees/{id}/documents      ← upload tài liệu

# Leave management
POST   /leaves                        ← đăng ký nghỉ phép
GET    /leaves                        ← danh sách đơn nghỉ
POST   /leaves/{id}/approve
POST   /leaves/{id}/reject

# Shift management
POST   /shifts
GET    /shifts
POST   /shifts/{id}/assign            ← gán ca cho nhân viên/phòng ban
```

---

## 5. Kiến trúc SaaS và multi-tenant

### 5.1. Công ty là tenant
- Mỗi công ty là một tenant, định danh bằng `companyId`
- Mỗi công ty có nhiều phòng ban, định danh bằng `departmentId`
- Nhân viên thuộc về 1 công ty và 1 phòng ban

### 5.2. Phân cấp dữ liệu
```
Company (tenant)
  └── Department (phòng ban)
        └── Employee (nhân viên)
              └── AttendanceRecord
              └── LeaveRequest
```

### 5.3. Tenant isolation
- Mọi query DB đều filter theo `companyId` lấy từ JWT
- Manager chỉ xem dữ liệu nhân viên trong `departmentId` của mình
- Backend không tin vào `companyId` hay `departmentId` từ request body — luôn lấy từ JWT token

---

## 6. Thiết kế user, role và quản trị tài khoản

### 6.1. Các loại user

#### Super Admin
- Quản lý toàn bộ nền tảng SaaS
- Tạo/khóa company

#### Company Admin
- Quản lý toàn bộ công ty mình
- Tạo phòng ban, tạo manager, tạo nhân viên
- Cấu hình geofence, ca làm việc
- Xem báo cáo toàn công ty

#### Manager
- Quản lý nhân viên trong phòng ban của mình
- Duyệt chấm công, duyệt nghỉ phép
- Xem báo cáo phòng ban

#### Employee
- Đăng nhập app
- Chấm công
- Đăng ký nghỉ phép
- Xem hồ sơ cá nhân

### 6.2. Phân quyền theo departmentId
- `MANAGER` chỉ có quyền trên nhân viên có cùng `departmentId`
- `COMPANY_ADMIN` có quyền trên toàn bộ `departmentId` trong `companyId` của mình
- Backend enforce: `WHERE company_id = $companyId AND department_id = $departmentId`

---

## 7. Thiết kế dữ liệu đề xuất

### 7.1. Bảng `companies`
```sql
companies
---------
company_id        UUID PK
name              VARCHAR(255)
status            VARCHAR(20)   -- ACTIVE / INACTIVE
created_at        TIMESTAMPTZ
updated_at        TIMESTAMPTZ
settings_json     JSONB
```

### 7.2. Bảng `departments`
```sql
departments
-----------
department_id     UUID PK
company_id        UUID FK → companies
name              VARCHAR(255)
description       TEXT
manager_user_id   UUID FK → users   -- manager phụ trách
status            VARCHAR(20)
created_at        TIMESTAMPTZ
```

### 7.3. Bảng `users`
```sql
users
-----
user_id           UUID PK
cognito_sub       VARCHAR(255) UNIQUE
company_id        UUID FK → companies
department_id     UUID FK → departments
email             VARCHAR(255)
role              VARCHAR(30)   -- SUPER_ADMIN / COMPANY_ADMIN / MANAGER / EMPLOYEE
status            VARCHAR(20)
created_at        TIMESTAMPTZ
```

### 7.4. Bảng `employees` (hồ sơ nhân sự)
```sql
employees
---------
employee_id       UUID PK
user_id           UUID FK → users
company_id        UUID FK → companies
department_id     UUID FK → departments
full_name         VARCHAR(255)
phone             VARCHAR(20)
date_of_birth     DATE
gender            VARCHAR(10)
address           TEXT
position          VARCHAR(100)   -- chức vụ
contract_type     VARCHAR(50)    -- FULL_TIME / PART_TIME / CONTRACT
start_date        DATE
face_id           VARCHAR(255)   -- FaceId từ Rekognition
face_s3_key       VARCHAR(500)
created_at        TIMESTAMPTZ
```

### 7.5. Bảng `attendance_records`
```sql
attendance_records
------------------
record_id         UUID PK
employee_id       UUID FK → employees
company_id        UUID FK → companies
department_id     UUID FK → departments
check_in_time     TIMESTAMPTZ
latitude          DECIMAL(10,8)
longitude         DECIMAL(11,8)
selfie_s3_key     VARCHAR(500)
face_similarity   DECIMAL(5,2)
geofence_result   VARCHAR(10)    -- INSIDE / OUTSIDE
status            VARCHAR(20)    -- AUTO_APPROVED / PENDING_REVIEW / REJECTED
reviewed_by       UUID FK → users
reviewed_at       TIMESTAMPTZ
created_at        TIMESTAMPTZ
```

### 7.6. Bảng `leave_requests`
```sql
leave_requests
--------------
leave_id          UUID PK
employee_id       UUID FK → employees
company_id        UUID FK → companies
department_id     UUID FK → departments
leave_type        VARCHAR(50)    -- ANNUAL / SICK / UNPAID / OTHER
start_date        DATE
end_date          DATE
total_days        DECIMAL(4,1)
reason            TEXT
status            VARCHAR(20)    -- PENDING / APPROVED / REJECTED
reviewed_by       UUID FK → users
reviewed_at       TIMESTAMPTZ
created_at        TIMESTAMPTZ
```

### 7.7. Bảng `geofences`
```sql
geofences
---------
geofence_id       UUID PK
company_id        UUID FK → companies
location_id       VARCHAR(100)
name              VARCHAR(255)
latitude          DECIMAL(10,8)
longitude         DECIMAL(11,8)
radius_meters     INTEGER
aws_geofence_id   VARCHAR(255)
created_at        TIMESTAMPTZ
UNIQUE(company_id, location_id)
```

---

## 8. Lộ trình phát triển (Roadmap)

| Phase | Module | Spec |
|-------|--------|------|
| Phase 1 | Hạ tầng AWS + Chấm công | `.kiro/specs/hr-saas-infrastructure/` |
| Phase 2 | Quản lý nhân sự (HR profile, phòng ban, nghỉ phép) | Sẽ tạo spec riêng |
| Phase 3 | Báo cáo & Analytics | Sẽ tạo spec riêng |
| Phase 4 | Mobile App | Sẽ tạo spec riêng |
| Phase 5 | Admin Web Portal | Sẽ tạo spec riêng |
