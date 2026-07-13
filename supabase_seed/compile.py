import json, glob, sys

sp = '/private/tmp/claude-501/-Users-zaknurie/a3537a7e-b4a8-41c9-af29-f7109f0c1150/scratchpad'

def load_all():
    qs = json.load(open(f'{sp}/names_of_allah.json'))
    for f in sorted(glob.glob(f'{sp}/out_chunk_*.json')):
        qs += json.load(open(f))
    return qs

def validate(qs):
    problems = []
    existing = {q['question_text'].strip().lower()
                for q in json.load(open(f'{sp}/existing_surah_questions.json'))}
    seen = set()
    ok = []
    for q in qs:
        t = q['question_text'].strip().lower()
        opts = q.get('options', [])
        if len(opts) != 4 or sum(1 for o in opts if o.get('correct')) != 1:
            problems.append(('bad options', q['question_text'])); continue
        if len({o['text'].strip().lower() for o in opts}) != 4:
            problems.append(('dup option', q['question_text'])); continue
        if q.get('difficulty') not in ('easy', 'medium', 'hard'):
            q['difficulty'] = 'medium'
        if t in existing or t in seen:
            problems.append(('duplicate', q['question_text'])); continue
        if not q.get('explanation'):
            problems.append(('no explanation', q['question_text'])); continue
        seen.add(t)
        ok.append(q)
    return ok, problems

def esc(s):
    return s.replace("'", "''")

def to_sql(qs):
    rows = []
    for q in qs:
        sid = q.get('surah_id')
        sid = 'NULL' if sid is None else str(sid)
        opts = esc(json.dumps(q['options']))
        rows.append(
            f"({sid}, '{q['category']}', '{esc(q['question_text'])}', "
            f"'multiple_choice', '{opts}'::jsonb, '{esc(q['explanation'])}', "
            f"'{q['difficulty']}')")
    return ("INSERT INTO quiz_questions (surah_id, category, question_text, "
            "question_type, options, explanation, difficulty) VALUES\n"
            + ",\n".join(rows) + ";\n")

if __name__ == '__main__':
    qs = load_all()
    ok, problems = validate(qs)
    print(f"loaded {len(qs)}, valid {len(ok)}, dropped {len(problems)}")
    for p in problems[:20]:
        print('  DROP', p[0], '—', p[1][:80])
    json.dump(ok, open(f'{sp}/all_new_questions.json', 'w'), indent=1)
    open(f'{sp}/insert_questions.sql', 'w').write(to_sql(ok))
    from collections import Counter
    c = Counter(q['category'] for q in ok)
    print(dict(c))
