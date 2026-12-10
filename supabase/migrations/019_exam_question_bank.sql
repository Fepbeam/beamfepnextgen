-- Solomon Exam Bank upgrade (migration 019)
-- Run after existing migrations 001-018. Safe to run more than once.
begin;

alter table public.questions
  add column if not exists exam_track text not null default 'general',
  add column if not exists grade text,
  add column if not exists grade_assignment text not null default 'difficulty_estimate',
  add column if not exists topic text not null default 'other',
  add column if not exists exam_source text not null default 'โจทย์ฝึก Solomon',
  add column if not exists source_type text not null default 'generated_practice',
  add column if not exists source_url text,
  add column if not exists source_year integer,
  add column if not exists source_note text,
  add column if not exists review_status text not null default 'needs_review',
  add column if not exists updated_at timestamptz not null default now();

-- Legacy rows have reliable subject/level from the original seed, but no topic evidence.
-- Keep them in their original subject and mark their topic for review instead of guessing.
update public.questions
set topic = 'other',
    review_status = 'needs_review',
    source_type = 'generated_practice',
    exam_track = 'general',
    updated_at = now()
where topic is null or btrim(topic) = '';

alter table public.questions drop constraint if exists questions_exam_track_check;
alter table public.questions add constraint questions_exam_track_check
  check (exam_track in ('general','highschool','posn','university'));
alter table public.questions drop constraint if exists questions_grade_assignment_check;
alter table public.questions add constraint questions_grade_assignment_check
  check (grade_assignment in ('explicit','difficulty_estimate','unspecified','curriculum_verified','teacher_assigned'));
alter table public.questions drop constraint if exists questions_source_type_check;
alter table public.questions add constraint questions_source_type_check
  check (source_type in ('official_verified','adapted_with_source','generated_practice'));
alter table public.questions drop constraint if exists questions_review_status_check;
alter table public.questions add constraint questions_review_status_check
  check (review_status in ('approved','needs_review','rejected','content_reviewed','answer_reviewed','verified_source'));
alter table public.questions drop constraint if exists questions_grade_check;
alter table public.questions add constraint questions_grade_check
  check (
    grade is null or
    (level='primary' and grade in ('p1','p2','p3','p4','p5','p6')) or
    (level='secondary' and grade in ('m1','m2','m3','m4','m5','m6')) or
    (level='university' and grade in ('u1','u2','u3','u4','u5','u6'))
  );
alter table public.questions drop constraint if exists questions_subject_topic_check;
alter table public.questions add constraint questions_subject_topic_check
  check (
    (subject='math' and topic in ('arithmetic','algebra','geometry','statistics','calculus','linear_algebra','other')) or
    (subject='science' and topic in ('biology','chemistry','physics','earth_space','other')) or
    (subject='english' and topic in ('vocabulary','grammar','reading','writing','other')) or
    (subject='thai' and topic in ('grammar_th','reading_th','literature','other')) or
    (subject='social' and topic in ('history','geography','civics','economics','other')) or
    (subject='iq' and topic in ('patterns','logic','spatial','other'))
  );

alter table public.questions drop constraint if exists questions_options_answer_check;
alter table public.questions add constraint questions_options_answer_check
  check (
    jsonb_typeof(opts)='array' and
    jsonb_array_length(opts)>=2 and
    answer>=0 and answer<jsonb_array_length(opts)
  ) not valid;
alter table public.questions drop constraint if exists questions_official_source_check;
alter table public.questions add constraint questions_official_source_check
  check (source_type<>'official_verified' or source_url is not null) not valid;

create index if not exists questions_filter_idx
  on public.questions(level, subject, exam_track, grade, topic, difficulty);
create index if not exists questions_review_idx
  on public.questions(review_status, subject, topic);
create index if not exists questions_source_idx
  on public.questions(source_type, source_year);

-- Question pool is restricted to approved items. The API should apply the same condition.
create or replace view public.approved_question_bank
with (security_invoker = true) as
select id, level, subject, difficulty, q, opts, answer, why,
       exam_track, grade, grade_assignment, topic, exam_source,
       source_type, source_url, source_year, source_note, review_status
from public.questions
where review_status='approved';

comment on table public.questions is
  'Question bank. subject/topic must match. Official questions require verifiable source_url and review_status=approved.';
comment on column public.questions.source_type is
  'official_verified only for verified public exam source; adapted_with_source for attributed adaptation; generated_practice for original practice.';
comment on column public.questions.answer is
  'Zero-based index into opts; must be independently checked before review_status=approved.';

commit;

-- Game and mock-exam tables required by the current Edge Function.
alter table public.game_rounds
  add column if not exists exam_track text not null default 'general';

alter table public.game_rounds drop constraint if exists game_rounds_exam_track_check;
alter table public.game_rounds add constraint game_rounds_exam_track_check
  check (exam_track in ('general','highschool','posn','university'));

create table if not exists public.mock_exam_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  exam_track text not null check (exam_track in ('general','highschool','posn','university')),
  level text not null check (level in ('primary','secondary','university')),
  subject text not null check (subject in ('all','math','science','english','thai','social','iq')),
  question_ids text[] not null default '{}',
  question_snapshot jsonb not null,
  question_count integer not null check (question_count > 0),
  duration_seconds integer not null check (duration_seconds > 0),
  pass_percent integer not null check (pass_percent between 50 and 80),
  started_at timestamptz not null default now(),
  ends_at timestamptz not null,
  answers jsonb not null default '[]'::jsonb,
  submitted_at timestamptz,
  correct_count integer not null default 0 check (correct_count >= 0),
  score_percent numeric(5,2),
  passed boolean not null default false,
  certificate_code text unique,
  created_at timestamptz not null default now()
);
create index if not exists mock_exam_attempts_user_created_idx
  on public.mock_exam_attempts(user_id, created_at desc);
create index if not exists mock_exam_attempts_certificate_idx
  on public.mock_exam_attempts(certificate_code) where certificate_code is not null;
alter table public.mock_exam_attempts enable row level security;
-- No client policies: the Edge Function accesses attempts through service_role.

-- Audit: inspect this result after running. Legacy records intentionally remain needs_review.
select subject, topic, exam_track, level, review_status, source_type, count(*) as question_count
from public.questions
group by subject, topic, exam_track, level, review_status, source_type
order by subject, topic, level, exam_track;
