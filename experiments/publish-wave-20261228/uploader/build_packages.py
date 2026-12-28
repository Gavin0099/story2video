"""Build private Studio packages from the local publication packs."""
import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PACKS = ROOT / 'artifacts' / 'publish-wave-20261228'
CHANNELS = {'W': 'UCJpx-XFeS91Vd26QokWAWOw', 'C': 'UCG_nXXBzgg54w2zhkZ33Row'}
ID = re.compile(r'D0[3-6]-([WC])[123]\Z')
CJK = re.compile(r'[\u3400-\u9fff]')


def read_json(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))


def digest(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b''):
            h.update(chunk)
    return h.hexdigest()


def descriptions(value):
    parts = value.strip().split('\n\n')
    if len(parts) != 3 or not all(p.strip() for p in parts):
        raise ValueError('description must have exactly English, Chinese and shared tag sections')
    en, zh, tail = parts
    lines = tail.splitlines()
    tags = lines[-1].strip()
    if (CJK.search(en) or not re.search(r'[A-Za-z]', en) or not CJK.search(zh)
            or not re.fullmatch(r'(?:#[\w]+\s*)+', tags)
            or any(CJK.search(line) or not line.strip() for line in lines[:-1])):
        raise ValueError('description language sections or hashtags are ambiguous')
    return en + '\n\n' + tail, zh + '\n\n' + tags


def flag(value, choices, name):
    if value not in choices:
        raise ValueError(f'unknown {name}: {value!r}')
    return choices[value]


def package(v, titles):
    ident = v['id']
    m = ID.fullmatch(ident)
    if not m:
        raise ValueError(f'invalid ID: {ident}')
    title = titles[ident]
    if not isinstance(title, str) or not title.endswith(' #Shorts') or len(title) > 100:
        raise ValueError(f'invalid Chinese title: {ident}')
    if not CJK.search(title) or '??' in title or '\ufffd' in title:
        raise ValueError(f'Chinese title is missing or garbled: {ident}')
    en, zh = descriptions(v['description_en_zh'])
    video = v['mp4_path']
    expected = v['mp4_sha256'] if m[1] == 'W' else v['sha256']
    actual = digest(video)
    if not re.fullmatch(r'[0-9a-fA-F]{64}', expected) or actual.lower() != expected.lower():
        raise ValueError(f'MP4 SHA-256 mismatch: {ident}')
    paths = ({'en': v['en_srt_path'], 'zh-Hant': v['zh_srt_path']} if m[1] == 'W'
             else {'en': v['subtitles']['en']['path'], 'zh-Hant': v['subtitles']['zh']['path']})
    return {'episode_id': ident, 'revision': 'v1', 'target_channel_id': CHANNELS[m[1]],
            'visibility': 'private', 'source_language': 'en-US',
            'made_for_kids': flag(v['audience'], {'Not made for kids': False, 'Made for kids': True}, 'audience'),
            'ai_disclosure': flag(v['altered_content'], {'Yes': True, 'No': False}, 'altered content'),
            'title_en': v['title_en'], 'title_zh_Hant': title,
            'description_en': en, 'description_zh_Hant': zh, 'video_path': video, 'sha256': actual,
            'subtitle_files': {k: {'sha256': digest(p), 'path': p} for k, p in paths.items()}}


def blocked_ids(ledger):
    if not ledger.exists():
        return set()
    data = read_json(ledger)
    # Accept an array of records or an ID-keyed object; unknown structures fail closed.
    if isinstance(data, dict) and set(data) == {'records'}:
        data = data['records']
    if isinstance(data, dict):
        records = []
        for ident, record in data.items():
            if not isinstance(record, dict):
                raise ValueError('invalid ledger record')
            records.append(dict(record, episode_id=ident))
    elif isinstance(data, list):
        records = data
    else:
        raise ValueError('invalid ledger')
    blocked = set()
    for record in records:
        if not isinstance(record, dict):
            raise ValueError('invalid ledger record')
        ident = record.get('episode_id', record.get('id', record.get('episode')))
        status = record.get('status', record.get('stage'))
        if not isinstance(ident, str) or not ID.fullmatch(ident) or not isinstance(status, str) or not status:
            raise ValueError('ledger record needs valid ID and status')
        if record.get('video_id') or status.lower() not in {'completed', 'complete', 'finished', 'done', 'cancelled', 'canceled'}:
            blocked.add(ident)
    return blocked


def build(out, only=None, ledger=None, packs=PACKS, titles_path=HERE / 'titles_zh.json'):
    out = Path(out).resolve()
    if not out.is_relative_to(HERE):
        raise ValueError('output must be inside uploader directory')
    videos = []
    for name in ('whynest-upload-packs.json', 'cluepause-upload-packs.json'):
        videos.extend(read_json(packs / name)['videos'])
    by_id = {v['id']: v for v in videos}
    if len(by_id) != len(videos):
        raise ValueError('duplicate IDs in publication packs')
    selected = list(by_id) if only is None else only
    if len(set(selected)) != len(selected) or any(x not in by_id for x in selected):
        raise ValueError('unknown or repeated requested ID')
    blocked = blocked_ids(Path(ledger) if ledger else HERE / 'ledger.json')
    if blocked.intersection(selected):
        raise ValueError('ledger blocks: ' + ', '.join(sorted(blocked.intersection(selected))))
    titles = read_json(titles_path)
    result = [package(by_id[ident], titles) for ident in selected]
    # Never overwrite existing output, so rollback preserves prior files.
    if any((out / (p['episode_id'] + '.json')).exists() for p in result):
        raise ValueError('output file already exists')
    out.mkdir(parents=True, exist_ok=True)
    written = []
    try:
        for p in result:
            dest = out / (p['episode_id'] + '.json')
            with dest.open('x', encoding='utf8', newline='\n') as f:
                written.append(dest)
                json.dump(p, f, ensure_ascii=False, indent=2)
                f.write('\n')
    except Exception:
        for dest in written:
            dest.unlink(missing_ok=True)
        raise
    return len(result)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', required=True)
    parser.add_argument('--only', nargs='+')
    parser.add_argument('--ledger', default=str(HERE / 'ledger.json'))
    args = parser.parse_args()
    try:
        count = build(args.out, args.only, args.ledger)
    except (ValueError, OSError, KeyError, TypeError) as exc:
        print(f'ERROR: {exc}', file=sys.stderr)
        return 1
    print(f'Built {count} private packages in {args.out}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
