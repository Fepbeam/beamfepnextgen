-- Granular question-bank filters: grade/year and curriculum topic.
alter table public.questions add column if not exists grade text;
alter table public.questions add column if not exists topic text;
create index if not exists questions_filter_idx on public.questions(level, grade, subject, topic, difficulty, exam_track);
-- Existing questions remain available under "all grades / all topics" until they are individually tagged.
