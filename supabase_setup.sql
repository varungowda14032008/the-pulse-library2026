-- Smart Campus Library Desk – RV University B.Tech CSE
-- Run this script once in your Supabase Dashboard -> SQL Editor

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Tables
CREATE TABLE IF NOT EXISTS public.students (
  usn text PRIMARY KEY,
  sl integer NOT NULL,
  name text NOT NULL,
  phone text DEFAULT '',
  email text DEFAULT '',
  uid text DEFAULT ''
);

CREATE TABLE IF NOT EXISTS public.librarians (
  id text PRIMARY KEY,
  name text NOT NULL,
  phone text DEFAULT '',
  email text DEFAULT '',
  uid text DEFAULT ''
);

CREATE TABLE IF NOT EXISTS public.books (
  id text PRIMARY KEY,
  title text NOT NULL,
  author text DEFAULT '',
  barcode text DEFAULT '',
  total integer NOT NULL DEFAULT 1,
  available integer NOT NULL DEFAULT 1,
  waitlist jsonb NOT NULL DEFAULT '[]'::jsonb
);

CREATE TABLE IF NOT EXISTS public.circulations (
  id text PRIMARY KEY,
  book_id text NOT NULL,
  title text NOT NULL,
  usn text NOT NULL,
  student_name text NOT NULL,
  student_phone text DEFAULT '',
  borrowed_at timestamptz NOT NULL DEFAULT now(),
  due_date timestamptz NOT NULL,
  is_returned boolean NOT NULL DEFAULT false,
  returned_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.requests (
  id text PRIMARY KEY,
  book_id text NOT NULL,
  title text NOT NULL,
  usn text NOT NULL,
  student_name text NOT NULL,
  student_phone text DEFAULT '',
  requested_at timestamptz NOT NULL DEFAULT now(),
  status text NOT NULL DEFAULT 'pending',
  decided_by text,
  decided_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.notifications (
  id text PRIMARY KEY,
  title text NOT NULL,
  text text NOT NULL,
  sender text DEFAULT 'Library',
  sent_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.settings (
  id text PRIMARY KEY,
  auto_issue boolean NOT NULL DEFAULT false
);

-- 2. Librarian registration RPC (validates master setup code)
CREATE OR REPLACE FUNCTION public.claim_librarian(
  p_id text,
  p_code text,
  p_email text,
  p_phone text DEFAULT ''
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_hash text;
  v_rows integer;
BEGIN
  v_hash := encode(digest('rvu-lib-master:' || coalesce(p_code, ''), 'sha256'), 'hex');
  IF v_hash <> 'f3089b06fc0b93d57eaf2f9d6c2a8403d50f14f7acc4bd65e3ccb709e3c303ab' THEN
    RETURN false;
  END IF;

  UPDATE public.librarians
  SET
    uid = coalesce(auth.uid()::text, ''),
    email = lower(trim(p_email)),
    phone = coalesce(p_phone, '')
  WHERE id = p_id
    AND (uid IS NULL OR uid = '');

  GET DIAGNOSTICS v_rows = ROW_COUNT;
  RETURN v_rows = 1;
END;
$$;

GRANT EXECUTE ON FUNCTION public.claim_librarian(text, text, text, text) TO authenticated;

-- 3. Row Level Security & Grants
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.books, public.circulations, public.requests, public.notifications, public.settings TO authenticated;
GRANT INSERT, UPDATE ON public.students TO authenticated;

ALTER TABLE public.students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.librarians ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.books ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.circulations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "students_select" ON public.students;
CREATE POLICY "students_select" ON public.students FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "students_update_auth" ON public.students;
CREATE POLICY "students_update_auth" ON public.students FOR UPDATE TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "librarians_select" ON public.librarians;
CREATE POLICY "librarians_select" ON public.librarians FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "books_select" ON public.books;
CREATE POLICY "books_select" ON public.books FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "books_write_auth" ON public.books;
CREATE POLICY "books_write_auth" ON public.books FOR ALL TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "circulations_select" ON public.circulations;
CREATE POLICY "circulations_select" ON public.circulations FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "circulations_write_auth" ON public.circulations;
CREATE POLICY "circulations_write_auth" ON public.circulations FOR ALL TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "requests_select" ON public.requests;
CREATE POLICY "requests_select" ON public.requests FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "requests_write_auth" ON public.requests;
CREATE POLICY "requests_write_auth" ON public.requests FOR ALL TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "notifications_select" ON public.notifications;
CREATE POLICY "notifications_select" ON public.notifications FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "notifications_write_auth" ON public.notifications;
CREATE POLICY "notifications_write_auth" ON public.notifications FOR ALL TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "settings_select" ON public.settings;
CREATE POLICY "settings_select" ON public.settings FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "settings_write_auth" ON public.settings;
CREATE POLICY "settings_write_auth" ON public.settings FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- 4. Seed initial data
INSERT INTO public.settings (id, auto_issue) VALUES ('main', false)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.librarians (id, name, phone, email, uid) VALUES
  ('LIB-01', 'Librarian 1', '', '', ''),
  ('LIB-02', 'Librarian 2', '', '', '')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.students (sl, usn, name, phone, email, uid) VALUES
  (1, 'RVUM26CSE122', 'NAVEEN KUMAR B', '', '', ''),
  (2, 'RVUM26CSE114', 'NIKHIL', '', '', ''),
  (3, 'RVUM26CSE104', 'PRAGATI AMAR GARUDKAR', '', '', ''),
  (4, 'RVUM26CSE103', 'SONAM PANDEY', '', '', ''),
  (5, 'RVUM26CSE016', 'ULLAS U', '', '', ''),
  (6, 'RVUM26CSE012', 'VAAGESH CHANDRA VALLAMKONDA', '', '', ''),
  (7, 'RVUM26CSE063', 'VARUN GOWDA U N', '', '', ''),
  (8, 'RVUM26CSE070', 'VARUN R M', '', '', ''),
  (9, 'RVUM26CSE039', 'VEDANTH G', '', '', ''),
  (10, 'RVUM26CSE090', 'VEJENDLA RISHIV', '', '', ''),
  (11, 'RVUM26CSE033', 'VIVAAN NAYAK', '', '', ''),
  (12, 'RVUM26CSE047', 'VIVIN PREMSAGAR K', '', '', ''),
  (13, 'RVUM26CSE031', 'YAJAT VINAY GHULE', '', '', ''),
  (14, 'RVUM26CSE179', 'YAKSHA M', '', '', ''),
  (15, 'RVUM26CSE135', 'A CHARAN TEJ', '', '', ''),
  (16, 'RVUM26CSE170', 'AMRUTH C N', '', '', ''),
  (17, 'RVUM26CSE116', 'ANANYA RANGAPPA LANGATI', '', '', ''),
  (18, 'RVUM26CSE120', 'BENAKA S', '', '', ''),
  (19, 'RVUM26CSE133', 'DARSHAN M PAWAR', '', '', ''),
  (20, 'RVUM26CSE142', 'DEEKSHA P', '', '', ''),
  (21, 'RVUM26CSE136', 'DHAWAN D GOWDA', '', '', ''),
  (22, 'RVUM26CSE174', 'DHIREN M', '', '', ''),
  (23, 'RVUM26CSE124', 'DHRUV R P', '', '', ''),
  (24, 'RVUM26CSE127', 'HAMSINI M D', '', '', ''),
  (25, 'RVUM26CSE126', 'HEMANTH KUMAR R', '', '', ''),
  (26, 'RVUM26CSE176', 'JAYANTH C S', '', '', ''),
  (27, 'RVUM26CSE165', 'JAYANTH.V', '', '', ''),
  (28, 'RVUM26CSE159', 'JITHYA SHREE C', '', '', ''),
  (29, 'RVUM26CSE111', 'K KHUSHAL KESHAV', '', '', ''),
  (30, 'RVUM26CSE141', 'MALLIKARJUNA', '', '', ''),
  (31, 'RVUM26CSE125', 'MANOJ L', '', '', ''),
  (32, 'RVUM26CSE112', 'MANYATHA S', '', '', ''),
  (33, 'RVUM26CSE128', 'NESARA M', '', '', ''),
  (34, 'RVUM26CSE109', 'NIVEDITHA M', '', '', ''),
  (35, 'RVUM26CSE131', 'POOJA S', '', '', ''),
  (36, 'RVUM26CSE140', 'POORVI', '', '', ''),
  (37, 'RVUM26CSE138', 'PRAJWAL PRABHAKAR KAPASHI', '', '', ''),
  (38, 'RVUM26CSE144', 'RAHUL S', '', '', ''),
  (39, 'RVUM26CSE119', 'ROOPESH K L', '', '', ''),
  (40, 'RVUM26CSE130', 'RUCHITHA R GOWDA', '', '', ''),
  (41, 'RVUM26CSE163', 'SAI RAKSHITH', '', '', ''),
  (42, 'RVUM26CSE113', 'SAIPRASAD', '', '', ''),
  (43, 'RVUM26CSE129', 'SAMARTH S SHETTY', '', '', ''),
  (44, 'RVUM26CSE095', 'SANATAWHEED MAHAMMAD YUSUF BETAGERI', '', '', ''),
  (45, 'RVUM26CSE123', 'SHISHIR D', '', '', ''),
  (46, 'RVUM26CSE132', 'SHUDANSHU BORDOLOI', '', '', ''),
  (47, 'RVUM26CSE171', 'SUDHARSAN SRINIVASAN', '', '', ''),
  (48, 'RVUM26CSE115', 'SUKANYA', '', '', ''),
  (49, 'RVUM26CSE177', 'SURPARAJU GNANA RUPINI', '', '', ''),
  (50, 'RVUM26CSE172', 'TANAY R MAAKAM', '', '', ''),
  (51, 'RVUM26CSE143', 'VIKAS MAHADEV PATTAR', '', '', '')
ON CONFLICT (usn) DO NOTHING;

INSERT INTO public.books (id, title, author, barcode, total, available, waitlist) VALUES
  ('CSE-101', 'Introduction to Algorithms 4th Ed', 'Cormen, Leiserson, Rivest, Stein', '9780262033848', 4, 3, '[]'::jsonb),
  ('CSE-103', 'Database System Concepts 7th Ed', 'Silberschatz, Korth, Sudarshan', '9780078022159', 4, 2, '[]'::jsonb),
  ('CSE-102', 'Operating System Concepts 10th Ed', 'Silberschatz, Galvin, Gagne', '9781118063330', 3, 2, '[]'::jsonb),
  ('CSE-104', 'Computer Networking: A Top-Down Approach 8th Ed', 'Kurose & Ross', '9780136681557', 3, 3, '[]'::jsonb),
  ('CSE-105', 'Compilers (Dragon Book)', 'Aho, Lam, Sethi, Ullman', '9780321486813', 2, 1, '[]'::jsonb),
  ('CSE-106', 'Introduction to the Theory of Computation 3rd Ed', 'Sipser', '9781133187790', 3, 3, '[]'::jsonb),
  ('CSE-107', 'Discrete Mathematics and Its Applications 8th Ed', 'Rosen', '9781259676512', 4, 3, '[]'::jsonb),
  ('BK-01', 'The Complete Reference C 4th Ed', 'Herbert Schildt', '', 2, 2, '[]'::jsonb),
  ('BK-02', 'Murach''s HTML and CSS', 'Anne Boehm, Zak Ruvalcaba', '', 1, 1, '[]'::jsonb),
  ('BK-03', 'Electronic Devices and Circuit Theory', 'Boylestad, Nashelsky', '', 1, 1, '[]'::jsonb),
  ('BK-04', 'Computer Systems: A Programmer''s Perspective', 'Bryant, O''Hallaron', '', 1, 1, '[]'::jsonb),
  ('BK-05', 'Digital Design 6th Ed', 'M. Morris Mano, Michael D. Ciletti', '', 1, 1, '[]'::jsonb),
  ('BK-06', 'Design Your Thinking', 'Pavan Soni', '', 1, 1, '[]'::jsonb),
  ('BK-07', 'Additive Manufacturing', 'Multiple authors', '', 1, 1, '[]'::jsonb),
  ('BK-08', 'JavaScript and jQuery', 'Jon Duckett', '', 1, 1, '[]'::jsonb),
  ('BK-09', 'Computer Fundamentals and Programming in C', 'Reema Thareja', '', 1, 1, '[]'::jsonb),
  ('BK-10', 'Basic Electrical and Electronics Engineering', 'S.K. Bhattacharya', '', 1, 1, '[]'::jsonb),
  ('BK-11', 'Basic Electrical Engineering', 'V.K. Mehta, Rohit Mehta', '', 1, 1, '[]'::jsonb),
  ('BK-12', 'Microelectronic Circuits: Theory and Applications 7th Ed', 'Sedra, Smith', '', 2, 2, '[]'::jsonb),
  ('BK-13', 'Don''t Make Me Think', 'Steve Krug', '', 1, 1, '[]'::jsonb),
  ('BK-14', 'Engineering Drawing', 'N.D. Bhatt', '', 1, 1, '[]'::jsonb),
  ('BK-15', 'Computer Aided Engineering Drawing', 'K.R. Gopalakrishna, Sudhir Gopalakrishna', '', 1, 1, '[]'::jsonb),
  ('BK-16', 'Let Us C 22nd Ed', 'Yashavant Kanetkar', '', 1, 1, '[]'::jsonb),
  ('BK-17', 'PHP and MySQL Web Development', 'Luke Welling, Laura Thomson', '', 1, 1, '[]'::jsonb),
  ('BK-18', 'JavaScript: The Definitive Guide', 'David Flanagan', '', 1, 1, '[]'::jsonb),
  ('BK-19', 'C How to Program', 'Paul Deitel, Harvey Deitel', '', 1, 1, '[]'::jsonb),
  ('BK-20', 'Introduction to Switching Theory & Logical Design', 'Fredrick J. Hill, Gerald R. Peterson', '', 1, 1, '[]'::jsonb),
  ('BK-21', 'Design Thinking for Strategic Innovation', 'Idris Mootee', '', 1, 1, '[]'::jsonb),
  ('BK-22', 'Designing for Growth', 'Jeanne Liedtka, Tim Ogilvie', '', 1, 1, '[]'::jsonb),
  ('BK-23', 'Learning PHP, MySQL & JavaScript', 'Robin Nixon', '', 1, 1, '[]'::jsonb),
  ('BK-24', 'Mastering Linux', 'Sunil K. Joseph, Surabhi Kurian', '', 1, 1, '[]'::jsonb),
  ('BK-25', 'Learning Web Design', 'Jennifer Niederst Robbins', '', 1, 1, '[]'::jsonb),
  ('BK-26', 'Learning React', 'Alex Banks, Eve Porcello', '', 1, 1, '[]'::jsonb),
  ('BK-27', 'Lean UX', 'Jeff Gothelf, Josh Seiden', '', 1, 1, '[]'::jsonb),
  ('BK-28', 'Linux Administration: A Beginner''s Guide', 'Wale Soyinka', '', 1, 1, '[]'::jsonb),
  ('BK-29', 'UNIX and Linux System Administration Handbook', 'Nemeth, Snyder, Hein, Whaley, Mackin', '', 1, 1, '[]'::jsonb),
  ('BK-30', 'Fundamentals of Logic Design', 'Charles H. Roth, Larry L. Kinney', '', 1, 1, '[]'::jsonb),
  ('BK-31', 'UNIX: Concepts and Applications', 'Sumitabha Das', '', 1, 1, '[]'::jsonb),
  ('BK-32', 'Project Guide to UX Design', 'Russ Unger, Carolyn Chandler', '', 1, 1, '[]'::jsonb),
  ('BK-33', 'Sprint', 'Jake Knapp', '', 1, 1, '[]'::jsonb),
  ('BK-34', 'Computer Programming in C', 'V. Rajaraman', '', 1, 1, '[]'::jsonb),
  ('BK-35', 'Basic Electrical Engineering (Cengage)', 'Multiple authors', '', 1, 1, '[]'::jsonb),
  ('BK-36', 'Programming in ANSI C 9th Ed', 'E. Balagurusamy', '', 1, 1, '[]'::jsonb),
  ('BK-37', 'The C Programming Language 2nd Ed', 'Brian W. Kernighan, Dennis M. Ritchie', '', 1, 1, '[]'::jsonb),
  ('BK-38', 'Electronic Circuits: Fundamentals and Applications', 'Mike Tooley', '', 1, 1, '[]'::jsonb),
  ('BK-39', 'Digital Fundamentals 11th Ed', 'Thomas L. Floyd', '', 1, 1, '[]'::jsonb),
  ('BK-40', 'Fundamentals of Digital Circuits 4th Ed', 'A. Anand Kumar', '', 1, 1, '[]'::jsonb)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.circulations (id, book_id, title, usn, student_name, student_phone, borrowed_at, due_date, is_returned) VALUES
  ('CIRC-101', 'CSE-102', 'Operating System Concepts 10th Ed', 'RVUM26CSE063', 'VARUN GOWDA U N', '', now() - interval '2 days', now() + interval '5 days', false)
ON CONFLICT (id) DO NOTHING;

-- 5. Enable Supabase Realtime for instant desk & student updates
DO $$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['books', 'circulations', 'requests', 'notifications', 'settings']
  LOOP
    BEGIN
      EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', t);
    EXCEPTION WHEN duplicate_object OR undefined_object THEN
      NULL;
    END;
  END LOOP;
END $$;

