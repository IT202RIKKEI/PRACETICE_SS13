USE practice3;

CREATE TABLE Students (
    StudentID INT PRIMARY KEY,
    Name VARCHAR(100),
    Age INT,
    Status VARCHAR(50),
    TotalCredits INT
);

CREATE TABLE Courses (
    CourseID INT PRIMARY KEY,
    CourseName VARCHAR(100),
    MaxStudents INT,
    CurrentStudents INT
);

CREATE TABLE Enrollments (
    EnrollmentID INT PRIMARY KEY,
    StudentID INT,
    CourseID INT,
    Grade FLOAT
);

CREATE TABLE Student_Logs (
    LogID INT PRIMARY KEY AUTO_INCREMENT,
    StudentID INT,
    ActionType VARCHAR(50),
    ActionDate DATETIME
);

CREATE TABLE Grade_History (
    HistoryID INT PRIMARY KEY AUTO_INCREMENT,
    EnrollmentID INT,
    OldGrade FLOAT,
    NewGrade FLOAT,
    ChangeDate DATETIME
);

CREATE TABLE Deleted_Students (
    StudentID INT PRIMARY KEY,
    Name VARCHAR(100),
    Age INT,
    Status VARCHAR(50),
    TotalCredits INT
);


INSERT INTO Students (StudentID, Name, Age, Status, TotalCredits) VALUES
(1, 'Nguyen Van A', 20, 'Studying', 45),
(2, 'Tran Thi B', 21, 'Studying', 115),
(3, 'Le Van C', 22, 'Studying', 125),
(4, 'Phan Thi D', 19, 'Studying', 15);

INSERT INTO Courses (CourseID, CourseName, MaxStudents, CurrentStudents) VALUES
-- (101, 'Co so du lieu', 40, 2),
(102, 'Lap trinh Web', 30, 0);
-- (103, 'Cau truc du lieu', 2, 2);

INSERT INTO Enrollments (EnrollmentID, StudentID, CourseID, Grade) VALUES
-- (1001, 1, 101, 8.5),
-- (1002, 2, 101, 7.0),
(1003, 3, 103, 9.0),
(1004, 1, 103, 6.5);

-- LỆNH XÓA
DROP TRIGGER IF EXISTS trg_students_logs;

-- Bài 1: Ghi log khi có sinh viên mới (AFTER INSERT) 
DELIMITER //
CREATE TRIGGER trg_students_logs
AFTER INSERT ON students
FOR EACH ROW
BEGIN
	-- thêm 1 hs vào log khi thêm hs vào bảng học sinh
    INSERT INTO student_logs(StudentID, ActionType, ActionDate)
    VALUES(NEW.StudentID, 'INSERT', CURRENT_TIMESTAMP);
END //





-- Bài 2: Chuẩn hóa dữ liệu đầu vào (BEFORE INSERT)

CREATE TRIGGER trg_data_standardization
BEFORE INSERT ON students
FOR EACH ROW
BEGIN
	-- tên student thành viết hoa toàn bộ
    SET NEW.Name = UPPER(NEW.name);
END //



-- Bài 3: Kiểm tra tính hợp lệ của dữ liệu (BEFORE INSERT)
CREATE TRIGGER trg_check_valid_age
BEFORE INSERT ON students
FOR EACH ROW
BEGIN 
	
    -- ktra sinh viên phải lớn 18
    IF NEW.Age < 18 THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sinh viên phải từ 18 tuổi trở lên';
	END IF;
END //


-- =================== Mức độ: Trung bình ==================

-- Bài 4: Lưu trữ lịch sử thay đổi điểm (AFTER UPDATE) =======================MD

CREATE TRIGGER trg_grade_history_log
AFTER UPDATE ON enrollments
FOR EACH ROW
BEGIN 
	--
    INSERT INTO grade_history(EnrollmentID, OldGrade, NewGrade, ChangeDate)
    VALUES (NEW.EnrollmentID, OLD.Grade, NEW.Grade, CURRENT_TIMESTAMP);

END //


-- Bài 5: Backup dữ liệu trước khi xóa (BEFORE DELETE)  =======================MD
CREATE TRIGGER trg_backup_deleted_student
BEFORE DELETE ON students
FOR EACH ROW
BEGIN
	-- lưu lại dữ liệu vào deleted_students trc khi xóa
    INSERT INTO deleted_students
    VALUES(OLD.StudentID, OLD.Name, OLD.Age, OLD.status , OLD.TotalCredits);
END //


-- Bài 6: Đồng bộ dữ liệu số lượng đăng ký (AFTER INSERT)  =======================MD
CREATE TRIGGER trg_update_student_in_course
AFTER INSERT ON enrollments
FOR EACH ROW
BEGIN 
	
    -- tự động thêm học sinh bên course khi có học sinh đăng kí vào khóa đó
    UPDATE courses
    SET CurrentStudents = CurrentStudents + 1
    WHERE CourseID = NEW.CourseID;

END //


-- Bài 7: Xử lý đồng bộ khi hủy đăng ký (AFTER DELETE) =======================MD
CREATE TRIGGER trg_delete_student_in_course
AFTER DELETE ON enrollments
FOR EACH ROW
BEGIN 
    -- tự động xóa học sinh bên course khi có học sinh  nghĩ khóa đó
    UPDATE courses
    SET CurrentStudents = CurrentStudents - 1
    WHERE CourseID = OLD.CourseID;
END //



-- ======================= Mức độ: Khó =======================

-- Bài 8: Giới hạn số lượng sinh viên trong lớp (BEFORE INSERT) HARD
CREATE TRIGGER trg_check_max_student_Course
BEFORE INSERT ON Enrollments
FOR EACH ROW
BEGIN
	-- khai báo biến local
    DECLARE v_max_Course_student INT;
    DECLARE v_current_student INT;
    
    -- lấy ra max student của course mình đang thêm hs vào
    SELECT MaxStudents, CurrentStudents 
    INTO v_max_Course_student, v_current_student 
    FROM courses
    WHERE CourseID = NEW.CourseID;
    
    
    -- kiểm tra nếu max = current thì k cho thêm nữa
    IF v_current_student >= v_max_Course_student  THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Môn học đã đủ số lượng sinh viên tối đa';
    END IF;
END //

DROP TRIGGER trg_status_check;
-- Bài 9: Ràng buộc logic khi cập nhật trạng thái (BEFORE UPDATE) HARD
CREATE TRIGGER trg_status_check
BEFORE UPDATE ON students
FOR EACH ROW
BEGIN

    -- LOGIC KTRA CAP NHAT TRANG THAI TOT NGHIEP
    IF NEW.Status = 'Graduated' AND NEW.TotalCredits < 120 THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sinh viên chưa đủ tín chỉ để tốt nghiệp';
	END IF;
END //


-- Bài 10: Xóa dữ liệu phân tầng (BEFORE DELETE) 
CREATE TRIGGER trg_delete_enrollments_before_delete_course
BEFORE DELETE ON Courses
FOR EACH ROW
BEGIN
	DELETE FROM enrollments
    WHERE CourseID = OLD.CourseID;
END //


-- Nhóm 1: Ràng buộc logic phức tạp (IF/ELSE, Aggregate Functions)


-- Bài 11: Ràng buộc số lượng môn học tối đa
CREATE TRIGGER trg_max_grade
BEFORE INSERT ON enrollments
FOR EACH ROW
BEGIN

	DECLARE v_total_course INT;
    
    -- đếm tổng số lượng môn học mà hs đã đăng kí
	SELECT COUNT(StudentID) INTO v_total_course
    FROM enrollments 
    WHERE StudentID = NEW.StudentID
    AND Grade IS NULL;
    
    -- Ktra > 5 thì k được thêm nữa
    IF v_total_course >= 5 THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sinh viên không được đăng kí cùng lúc 5 môn';
	END IF;
END //

-- Bài 12: Chặn giảm sức chứa lớp học vô lý 
DROP TRIGGER voly_capacity_class;

CREATE TRIGGER voly_capacity_class
BEFORE UPDATE ON courses
FOR EACH ROW
BEGIN 

    IF NEW.MaxStudents < OLD.CurrentStudents THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sức chứa tối đa không thể nhỏ hơn số lượng sinh viên đang học thực tế';
	END IF;
END //

-- Bài 13: Bảo vệ trạng thái dữ liệu vĩnh viễn 
CREATE TRIGGER trg_lock_status_permanent
BEFORE UPDATE ON students
FOR EACH ROW
BEGIN
	
    
    -- CHECK NẾU BỊ ĐUỔI HỌC HOẶC ĐÃ TỐT NGHIỆP THÌ K DC THAY ĐỔI BẤT CỨ CÁI GÌ 
    IF OLD.status = 'Graduated' OR OLD.status = 'Expelled' THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '"Không thể thay đổi trạng thái của sinh viên đã tốt nghiệp hoặc bị đuổi học';
	END IF;
    
END //

-- Bài 14: Cảnh báo xóa khóa học
CREATE TRIGGER trg_check_currentstudent_before_delete
BEFORE DELETE ON courses
FOR EACH ROW
BEGIN
	
    -- KTRA CURRENT STUDENT PHAI = 0 TRUOC KHI XOA COURSE
    IF OLD.CurrentStudents > 0 THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Môn học đang có sinh viên theo học, không thể xóa';
	END IF;
END //

-- Nhóm 2: Cập nhật dây chuyền (Cascading Updates & Multi-Table DML)

-- Bài 15: Xử lý dây chuyền khi sinh viên bị đình chỉ
DROP TRIGGER trg_Suspended_student;
CREATE TRIGGER trg_Suspended_student 
AFTER UPDATE ON students
FOR EACH ROW
BEGIN
	-- ktra xem co phai la bi dinh chi k?
    IF OLD.Status <> 'Suspended' AND NEW.status = 'Suspended'  THEN
		-- xoa tat ca môn hc dki r nhma ch có điểm
        DELETE FROM Enrollments 
        WHERE StudentID = NEW.StudentID AND Grade IS NULL;
        
        -- insert vào student_log
        INSERT INTO student_logs(StudentID, ActionType, ActionDate)
        VALUES(NEW.StudentID, 'AUTO DROP COURSES', CURRENT_TIMESTAMP);
	END IF;
END //

DROP TRIGGER trg_auto_add_credit;
-- Bài 16: Tự động cộng tín chỉ khi thi qua môn
CREATE TRIGGER trg_auto_add_credit
AFTER UPDATE ON enrollments
FOR EACH ROW
BEGIN
	IF (OLD.grade IS NULL OR OLD.grade < 5) AND NEW.grade >= 5 THEN
		-- Tự động tăng TotalCredits của sinh viên đó trong bảng Students thêm 3.
		UPDATE students
        SET TotalCredits = TotalCredits + 3
        WHERE StudentID = NEW.StudentID;
        
        -- Ghi một log vào Student_Logs với ActionType là 'EARNED 3 CREDITS'.
        INSERT INTO student_logs(StudentID, ActionType, ActionDate)
        VALUES(NEW.StudentID, 'EARNED 3 CREDITS', CURRENT_TIMESTAMP);
        
    END IF;
END //

-- Bài 17: Log lịch sử có điều kiện 
DROP TRIGGER trg_grade_history_log_extend;
CREATE TRIGGER trg_grade_history_log_extend
AFTER UPDATE ON enrollments
FOR EACH ROW
BEGIN 
	-- chỉ lưu khi điểm thực sự thay đổi và trên lệch giữa điểm cũ và mới là 2
	IF OLD.grade <> NEW.grade AND ABS(OLD.Grade - NEW.Grade) > 2 THEN
		INSERT INTO grade_history(EnrollmentID, OldGrade, NewGrade, ChangeDate)
		VALUES (NEW.EnrollmentID, OLD.Grade, NEW.Grade, CURRENT_TIMESTAMP);
	END IF;
END //

-- Bài 18: Quy trình hoàn tất môn học
CREATE TRIGGER trg_done_course
AFTER UPDATE ON enrollments
FOR EACH ROW
BEGIN
		DECLARE v_current_student INT;
        
	-- cập nhật điểm từ null sang có điểm 
	IF OLD.grade IS NULL AND NEW.grade >= 0 THEN
        -- tự động giảm học sinh
        UPDATE courses
        SET CurrentStudents = CurrentStudents - 1
        WHERE CourseID = NEW.CourseID;

		-- lấy sl hs hiện tại sau khi trừ
        SELECT CurrentStudents INTO v_current_student 
        FROM courses WHERE CourseID = NEW.CourseID;
		
        -- CurrentStudents = 0 thì thêm vào log
        IF v_current_student = 0 THEN
			INSERT INTO student_logs(StudentID, ActionType, ActionDate)
			VALUES(NEW.StudentID, CONCAT('COURSE EMPTY', NEW.CourseID)  , CURRENT_TIMESTAMP);
		END IF;
	END IF;
END //


-- Nhóm 3: Logic Business thực tế (Kết hợp Query Phức tạp)
-- Bài 19: Xét duyệt Học bổng tự động

DROP TRIGGER trg_scholarship_check;

CREATE TRIGGER trg_scholarship_check
AFTER UPDATE ON enrollments
FOR EACH ROW
BEGIN

	DECLARE v_total_student_credits INT;
    
    -- cập nhật điểm từ 9 trở lên 
    IF NEW.grade <> OLD.Grade AND NEW.grade >= 9 THEN
		-- TRUY VAN TONG SO TIN CHI 
		SELECT TotalCredits INTO v_total_student_credits 
        FROM students
        WHERE StudentID = NEW.StudentID;
        
        -- ktra xem tin chi co >= ko, co thi them vao ds xet hb
        
        IF v_total_student_credits >= 100 THEN
			INSERT INTO scholarship_candidates(StudentID, AchieveDate)
            VALUES(NEW.StudentID, CURRENT_TIMESTAMP);
			
	END IF;
END IF;

DELIMITER ;

-- BÀI 20

DELIMITER //
CREATE TRIGGER trg_new_admission
AFTER INSERT ON students
FOR EACH ROW
BEGIN

	DECLARE v_new_enrollment_id INT;
    -- Ghi log 'NEW ADMISSION' vào bảng Student_Logs.
	INSERT INTO student_logs(StudentID, ActionType, ActionDate)
	VALUES(NEW.StudentID, 'NEW ADMISSION' , CURRENT_TIMESTAMP);
	
    -- tìm enrollmentid LỚN NHẤT
    SELECT IFNULL(MAX(EnrollmentID), 1000) + 1
    INTO v_new_enrollment_id
    FROM enrollments;
    
    -- Tự động đăng ký cho sinh viên đó vào môn học có CourseID = 101
    INSERT INTO enrollments(EnrollmentID, StudentID, CourseID, Grade)
    VALUES(v_new_enrollment_id,NEW.StudentID, 101, NULL);
END //


DELIMITER ;  -- dấu biến đổi lại kí tự là ; cho các câu lệnh bên dưới


INSERT INTO students(StudentID, Name, Age , Status, TotalCredits)
VALUES(5,'Phước Lộc', 18 , TotalCredits, 0);

SHOW CREATE TABLE students;
