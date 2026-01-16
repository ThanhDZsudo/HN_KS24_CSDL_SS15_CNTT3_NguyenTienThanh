/*
 * DATABASE SETUP - SESSION 15 EXAM
 * Database: StudentManagement
 */

DROP DATABASE IF EXISTS StudentManagement;
CREATE DATABASE StudentManagement;
USE StudentManagement;

-- =============================================
-- 1. TABLE STRUCTURE
-- =============================================

-- Table: Students
CREATE TABLE Students (
    StudentID CHAR(5) PRIMARY KEY,
    FullName VARCHAR(50) NOT NULL,
    TotalDebt DECIMAL(10,2) DEFAULT 0
);

-- Table: Subjects
CREATE TABLE Subjects (
    SubjectID CHAR(5) PRIMARY KEY,
    SubjectName VARCHAR(50) NOT NULL,
    Credits INT CHECK (Credits > 0)
);

-- Table: Grades
CREATE TABLE Grades (
    StudentID CHAR(5),
    SubjectID CHAR(5),
    Score DECIMAL(4,2) CHECK (Score BETWEEN 0 AND 10),
    PRIMARY KEY (StudentID, SubjectID),
    CONSTRAINT FK_Grades_Students FOREIGN KEY (StudentID) REFERENCES Students(StudentID),
    CONSTRAINT FK_Grades_Subjects FOREIGN KEY (SubjectID) REFERENCES Subjects(SubjectID)
);

-- Table: GradeLog
CREATE TABLE GradeLog (
    LogID INT PRIMARY KEY AUTO_INCREMENT,
    StudentID CHAR(5),
    OldScore DECIMAL(4,2),
    NewScore DECIMAL(4,2),
    ChangeDate DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- =============================================
-- 2. SEED DATA
-- =============================================

-- Insert Students
INSERT INTO Students (StudentID, FullName, TotalDebt) VALUES 
('SV01', 'Ho Khanh Linh', 5000000),
('SV03', 'Tran Thi Khanh Huyen', 0);

-- Insert Subjects
INSERT INTO Subjects (SubjectID, SubjectName, Credits) VALUES 
('SB01', 'Co so du lieu', 3),
('SB02', 'Lap trinh Java', 4),
('SB03', 'Lap trinh C', 3);

-- Insert Grades
INSERT INTO Grades (StudentID, SubjectID, Score) VALUES 
('SV01', 'SB01', 8.5), -- Passed
('SV03', 'SB02', 3.0); -- Failed

-- End of File


-- II. Nội dung yêu cầu
-- PHẦN A – CƠ BẢN (4 điểm)
-- Mục tiêu: Kiểm tra cú pháp cơ bản và hiểu biết về thời điểm kích hoạt (BEFORE/AFTER).
-- Câu 1 (Trigger - 2đ): Nhà trường yêu cầu điểm số (Score) nhập vào hệ thống phải luôn hợp
-- lệ (từ 0 đến 10). Hãy viết một Trigger có tên tg_CheckScore chạy trước khi thêm
-- (BEFORE INSERT) dữ liệu vào bảng Grades.
-- ● Nếu người dùng nhập Score < 0 thì tự động gán về 0.
-- ● Nếu người dùng nhập Score > 10 thì tự động gán về 10.
delimiter $$
create trigger tg_checkscore
before insert on Grades
for each row
begin
    if new.Score < 0 then
        set new.Score = 0;
    elseif new.Score > 10 then
        set new.Score = 10;
    end if;
end $$


-- Câu 2 (Transaction - 2đ): Viết một đoạn script sử dụng Transaction để thêm một sinh viên
-- mới. Yêu cầu đảm bảo tính trọn vẹn "All or Nothing" của dữ liệu:
-- 1. Bắt đầu Transaction.
-- 2. Thêm sinh viên mới vào bảng Students: StudentID = 'SV02', FullName = 'Ha Bich
-- Ngoc'.
-- 3. Cập nhật nợ học phí (TotalDebt) cho sinh viên này là 5,000,000.
-- 4. Xác nhận (COMMIT) Transaction.
start transaction;
set autocommit = 0;
insert into Students (StudentID, FullName) 
values ('SV02', 'Ha Bich Ngoc');
update Students 
set TotalDebt = 5000000 
where StudentID = 'SV02';
commit;

-- PHẦN B – KHÁ (3 điểm)
-- Câu 3 (Trigger - 1.5đ): Để chống tiêu cực trong thi cử, mọi hành động sửa đổi điểm số cần
-- được ghi lại. Hãy viết Trigger tên tg_LogGradeUpdate chạy sau khi cập nhật (AFTER
-- UPDATE) trên bảng Grades.
-- ● Yêu cầu: Khi điểm số thay đổi, hãy tự động chèn một dòng vào bảng GradeLog với
-- các thông tin: StudentID, OldScore (lấy từ OLD), NewScore (lấy từ NEW), và
-- ChangeDate là thời gian hiện tại (NOW()).
delimiter $$
create trigger tg_loggradeupdate
after update on Grades
for each row
begin
    if old.Score <> new.Score then
        insert into GradeLog (StudentID, OldScore, NewScore, ChangeDate)
        values (old.StudentID, old.Score, new.Score, now());
    end if;
end $$

-- Câu 4 (Transaction & Procedure cơ bản - 1.5đ): Viết một Stored Procedure đơn
-- giản tên sp_PayTuition thực hiện việc đóng học phí cho sinh viên 'SV01' với số tiền
-- 2,000,000.
-- ● Bắt đầu Transaction.
-- ● Trừ 2,000,000 trong cột TotalDebt của bảng Students (StudentID = 'SV01').
-- ● Kiểm tra logic: Nếu sau khi trừ, TotalDebt < 0, hãy ROLLBACK để hủy bỏ.
-- Ngược lại, hãy COMMIT.
delimiter $$
create procedure sp_paytuition()
begin
    start transaction;
    set autocommit = 0;
    update Students 
    set TotalDebt = TotalDebt - 2000000 
    where StudentID = 'SV01';
    select TotalDebt into @check_debt 
    from Students 
    where StudentID = 'SV01';
    if (@check_debt < 0) then
        signal sqlstate '45000'
        set message_text = 'Số tiền đóng vượt quá số còn nợ';
        rollback;
    else
        commit;
    end if;
end $$

-- PHẦN C – GIỎI (3 điểm)
-- Câu 5 (Trigger nâng cao - 1.5đ): Viết Trigger tên tg_PreventPassUpdate.
-- ● Quy tắc nghiệp vụ: Sinh viên đã qua môn (Điểm cũ >= 4.0) thì không được phép sửa
-- điểm nữa để đảm bảo tính minh bạch.
-- ● Yêu cầu: Viết trigger BEFORE UPDATE trên bảng Grades. Nếu OldScore
-- (OLD.Score) >= 4.0, hãy hủy thao tác cập nhật bằng cách phát sinh lỗi (Sử dụng
-- SIGNAL SQLSTATE với thông báo lỗi tùy ý).
delimiter $$
create trigger tg_preventpassupdate
before update on Grades
for each row
begin
    if old.Score >= 4.0 then
        signal sqlstate '45000'
        set message_text = 'Không sửa điểm sinh viên đã qua môn';
    end if;
end $$

-- Câu 6 (Stored Procedure & Transaction - 1.5đ): Viết một Stored Procedure tên
-- sp_DeleteStudentGrade nhận vào p_StudentID và p_SubjectID. Thủ tục này thực hiện việc
-- sinh viên xin hủy môn học nhưng phải đảm bảo an toàn dữ liệu:
-- 1. Bắt đầu Transaction.
-- 2. Lưu điểm hiện tại của sinh viên vào bảng GradeLog (Ghi chú: coi như điểm mới
-- NewScore là NULL) để lưu vết trước khi xóa.
-- 3. Thực hiện lệnh xóa (DELETE) dòng dữ liệu tương ứng trong bảng Grades.
-- 4. Kiểm tra: Nếu không tìm thấy dòng dữ liệu nào được xóa (dùng hàm
-- ROW_COUNT() trả về 0), hãy ROLLBACK.
-- 5. Nếu xóa thành công, hãy COMMIT.
delimiter $$
create procedure sp_deletestudentgrade(id_student_in char(5), id_subject_in char(5))
begin
    start transaction;
    set autocommit = 0;
    select Score into @old_score 
    from Grades 
    where StudentID = id_student_in and SubjectID = id_subject_in;
    if (@old_score is null) then
        signal sqlstate '45000'
        set message_text = 'Không tìm thấy dữ liệu';
        rollback;
    else
        insert into GradeLog(StudentID, OldScore, NewScore, ChangeDate)
        values (id_student_in, @old_score, null, now());
        delete from Grades 
        where StudentID = id_student_in and SubjectID = id_subject_in;
        commit;
    end if;
end $$
delimiter ;

call sp_paytuition();
call sp_deletestudentgrade('SV01', 'SB01');