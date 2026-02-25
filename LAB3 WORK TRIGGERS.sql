CREATE SCHEMA IF NOT EXISTS applied_db_triggers;
SET search_path TO applied_db_triggers;

CREATE TABLE IF NOT EXISTS students_mu (
student_id SERIAL PRIMARY KEY,
reg_no VARCHAR(20) UNIQUE NOT NULL,
full_name VARCHAR(100) NOT NULL,
course_code VARCHAR(20) NOT NULL,
marks INTEGER,
grade VARCHAR(2),
created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
updated_at TIMESTAMP
)

CREATE TABLE IF NOT EXISTS student_audit (
audit_id BIGSERIAL PRIMARY KEY,
action_type VARCHAR(10) NOT NULL,
student_id INTEGER,
reg_no VARCHAR(20),
old_marks INTEGER,
new_marks INTEGER,
old_grade VARCHAR(2),
new_grade VARCHAR(2),
changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
changed_by TEXT DEFAULT CURRENT_USER
);

INSERT INTO students_mu (reg_no, full_name, course_code, marks)
VALUES
('2026001', 'Alice Banda', 'ADB201', 78),
('2026002', 'Brian Phiri', 'ADB201', 62),
('2026003', 'Chipo Tembo', 'ADB201', 49);

SELECT * FROM students_mu;

CREATE OR REPLACE FUNCTION fn_students_validate_and_grade()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
IF NEW.marks IS NOT NULL AND (NEW.marks < 0 OR NEW.marks > 100) THEN
RAISE EXCEPTION 'Marks must be between 0 and 100. You entered: %', NEW.marks;
END IF;
IF NEW.marks IS NOT NULL THEN
NEW.grade :=
CASE
WHEN NEW.marks >= 80 THEN 'A'
WHEN NEW.marks >= 70 THEN 'B'
WHEN NEW.marks >= 60 THEN 'C'
WHEN NEW.marks >= 50 THEN 'D'
ELSE 'F'
END;
END IF;
IF TG_OP = 'INSERT' THEN
NEW.created_at := COALESCE(NEW.created_at, CURRENT_TIMESTAMP);
ELSIF TG_OP = 'UPDATE' THEN
NEW.updated_at := CURRENT_TIMESTAMP;
END IF;
RETURN NEW;
END;
$$;

CREATE TRIGGER trg_students_validate_grade
BEFORE INSERT OR UPDATE OF marks
ON students_mu
FOR EACH ROW
EXECUTE FUNCTION fn_students_validate_and_grade();

SELECT student_id, reg_no, full_name, marks, grade, created_at, updated_at
FROM students_mu
ORDER BY student_id;

INSERT INTO students_mu (reg_no, full_name, course_code, marks)
VALUES ('20260044', 'Nicholas Bwalya', 'ADB201', 65);

INSERT INTO students_mu (reg_no, full_name, course_code, marks)
VALUES ('2026005', 'Evans Mwila', 'ADB201', 120);

UPDATE students_mu
SET marks = 72
WHERE reg_no = '2026003';

SELECT reg_no, full_name, marks, grade, updated_at
FROM students_mu
WHERE reg_no = '2026003';

CREATE OR REPLACE FUNCTION fn_students_audit()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
IF TG_OP = 'INSERT' THEN
INSERT INTO student_audit (
action_type, student_id, reg_no,
old_marks, new_marks, old_grade, new_grade
)
VALUES (
'INSERT', NEW.student_id, NEW.reg_no,
NULL, NEW.marks, NULL, NEW.grade
);
RETURN NEW;
ELSIF TG_OP = 'UPDATE' THEN
INSERT INTO student_audit (
action_type, student_id, reg_no,
old_marks, new_marks, old_grade, new_grade
)
VALUES (
'UPDATE', NEW.student_id, NEW.reg_no,
OLD.marks, NEW.marks, OLD.grade, NEW.grade
);
RETURN NEW;
ELSIF TG_OP = 'DELETE' THEN
INSERT INTO student_audit (
action_type, student_id, reg_no,
old_marks, new_marks, old_grade, new_grade
)
VALUES (
'DELETE', OLD.student_id, OLD.reg_no,
OLD.marks, NULL, OLD.grade, NULL
);
RETURN OLD;
END IF;
RETURN NULL;
END;
$$;

CREATE TRIGGER trg_students_audit
AFTER INSERT OR UPDATE OR DELETE
ON students_mu
FOR EACH ROW


EXECUTE FUNCTION fn_students_audit();

INSERT INTO students_mu (reg_no, full_name, course_code, marks)
VALUES ('2026006', 'Faith Sinyangwe', 'ADB201', 67);

UPDATE students_mu
SET marks = 87
WHERE reg_no = '20260040';

DELETE FROM students_mu
WHERE reg_no = '2026001';

SELECT audit_id, action_type, reg_no, old_marks, new_marks, old_grade, new_grade,
changed_at, changed_by
FROM student_audit
ORDER BY audit_id;

ALTER TABLE students_mu DISABLE TRIGGER trg_students_audit;

INSERT INTO students_mu (reg_no, full_name, course_code, marks)
VALUES ('2026007', 'Gift Lungu', 'ADB201', 58);

SELECT reg_no, full_name, marks, grade
FROM students_mu
WHERE reg_no = '2026007';

SELECT * FROM student_audit
WHERE reg_no = '2026007';

ALTER TABLE students_mu ENABLE TRIGGER trg_students_audit;

UPDATE students_mu
SET marks = 84
WHERE reg_no = '2026004';
SELECT reg_no, marks, grade
FROM students_mu
WHERE reg_no = '2026004';

DROP TRIGGER IF EXISTS trg_students_audit ON students_mu;

DROP TRIGGER IF EXISTS trg_students_validate_grade ON students_mu;

DROP FUNCTION IF EXISTS fn_students_audit();
DROP FUNCTION IF EXISTS fn_students_validate_and_grade();

CREATE OR REPLACE VIEW v_student_entry AS
SELECT reg_no, full_name, course_code, marks
FROM students_mu;

CREATE OR REPLACE FUNCTION fn_v_student_entry_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
INSERT INTO students_mu (reg_no, full_name, course_code, marks)
VALUES (NEW.reg_no, NEW.full_name, NEW.course_code, NEW.marks);
RETURN NEW;
END;
$$;

CREATE TRIGGER trg_v_student_entry_insert
INSTEAD OF INSERT ON v_student_entry
FOR EACH ROW
EXECUTE FUNCTION fn_v_student_entry_insert();

INSERT INTO v_student_entry (reg_no, full_name, course_code, marks)
VALUES ('2026008', 'Henry Mulenga', 'ADB201', 76)

SELECT * FROM students_mu WHERE reg_no = '2026008';

