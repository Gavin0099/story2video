import json
import tempfile
import unittest
from pathlib import Path
import build_packages as b


class BuildTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(dir=b.HERE)
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.packs = self.root / 'packs'
        self.packs.mkdir()
        self.out = self.root / 'out'
        self.titles = self.root / 'titles.json'
        self.ledger = self.root / 'ledger.json'
        self.video = self.root / 'video.mp4'
        self.en = self.root / 'en.srt'
        self.zh = self.root / 'zh.srt'
        for p in (self.video, self.en, self.zh):
            p.write_text(p.name, encoding='utf8')
        common = {'title_en': 'A title #Shorts', 'description_en_zh': 'English description.\n\n中文說明。\n\n#Shorts',
                  'audience': 'Not made for kids', 'altered_content': 'Yes', 'mp4_path': str(self.video)}
        self.w = dict(common, id='D03-W1', mp4_sha256=b.digest(self.video), en_srt_path=str(self.en), zh_srt_path=str(self.zh))
        self.c = dict(common, id='D03-C1', sha256=b.digest(self.video), subtitles={'en': {'path': str(self.en)}, 'zh': {'path': str(self.zh)}})
        self.save()

    def save(self):
        for name, item in [('whynest', self.w), ('cluepause', self.c)]:
            (self.packs / (name + '-upload-packs.json')).write_text(json.dumps({'videos': [item]}), encoding='utf8')
        self.titles.write_text(json.dumps({'D03-W1': '標題 #Shorts', 'D03-C1': '謎題 #Shorts'}), encoding='utf8')

    def build(self):
        return b.build(self.out, ledger=self.ledger, packs=self.packs, titles_path=self.titles)

    def test_normal_private_channel_and_subtitle_hash(self):
        self.assertEqual(self.build(), 2)
        w = b.read_json(self.out / 'D03-W1.json')
        c = b.read_json(self.out / 'D03-C1.json')
        self.assertEqual((w['visibility'], c['visibility']), ('private', 'private'))
        self.assertEqual(w['target_channel_id'], b.CHANNELS['W'])
        self.assertEqual(c['target_channel_id'], b.CHANNELS['C'])
        self.assertEqual(w['subtitle_files']['en']['sha256'], b.digest(self.en))
        self.assertFalse(w['made_for_kids'])
        self.assertTrue(w['ai_disclosure'])
        self.assertTrue(w['description_en'].endswith('#Shorts'))
        self.assertTrue(w['description_zh_Hant'].endswith('#Shorts'))

    def test_hash_mismatch_rolls_back_batch(self):
        self.c['sha256'] = '0' * 64
        self.save()
        with self.assertRaisesRegex(ValueError, 'SHA-256'):
            self.build()
        self.assertFalse(self.out.exists())

    def test_duplicate_video_id_rejected(self):
        self.ledger.write_text(json.dumps([{'id': 'D03-W1', 'status': 'completed', 'video_id': 'abc'}]))
        with self.assertRaisesRegex(ValueError, 'ledger blocks'):
            self.build()
        self.assertFalse(self.out.exists())

    def test_pending_rejected(self):
        self.ledger.write_text(json.dumps([{'episode_id': 'D03-C1', 'status': 'pending', 'video_id': None}]))
        with self.assertRaisesRegex(ValueError, 'ledger blocks'):
            self.build()

    def test_ambiguous_description_rejected(self):
        self.c['description_en_zh'] = 'English and 中文 #Shorts'
        self.save()
        with self.assertRaisesRegex(ValueError, 'description'):
            self.build()
        self.assertFalse(self.out.exists())

    def test_garbled_chinese_title_rejected(self):
        for bad in ('???? #Shorts', '標題?? #Shorts', 'English #Shorts'):
            with self.subTest(bad=bad):
                self.titles.write_text(json.dumps({'D03-W1': bad, 'D03-C1': '謎題 #Shorts'}), encoding='utf8')
                with self.assertRaisesRegex(ValueError, 'garbled'):
                    self.build()
                self.assertFalse(self.out.exists())

    def test_shipped_titles_are_readable(self):
        titles = b.read_json(b.HERE / 'titles_zh.json')
        self.assertEqual(len(titles), 24)
        for ident, title in titles.items():
            self.assertRegex(ident, b.ID)
            self.assertRegex(title, b.CJK)
            self.assertNotIn('??', title)

    def test_unknown_flag_rejected(self):
        self.w['altered_content'] = 'unknown'
        self.save()
        with self.assertRaisesRegex(ValueError, 'unknown altered'):
            self.build()

    def test_existing_file_preserved(self):
        self.out.mkdir()
        existing = self.out / 'D03-C1.json'
        existing.write_text('existing')
        with self.assertRaisesRegex(ValueError, 'already exists'):
            self.build()
        self.assertEqual(existing.read_text(), 'existing')
        self.assertFalse((self.out / 'D03-W1.json').exists())


if __name__ == '__main__':
    unittest.main()
