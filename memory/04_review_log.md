# Review Log

## Entries

- Append review summaries and validation history here.

<!-- memory_record_projection:review-log:0f12226d90a52eee60a982d08904846cded53337044aade9455aa3d042c30bb5 -->
### Canonical memory checkpoint — whynest-script-batch-001-20261122

- Writer: `governance_tools.memory_record`
- Record identity: `0f12226d90a52eee60a982d08904846cded53337044aade9455aa3d042c30bb5`
- Commit binding: `7031c2faacf165d1b5d4abe7b93079656cbefcc4` (bound)
- Record: WhyNest Lab 首批 WNL-022～031 共十篇雙語稿、分鏡、事實與圖解審查及二十份獨立盲評均通過。每份盲評 88～97 分，門檻 85。獨立交付審查確認最終暫存內容無 P0/P1。收錄稿件、公開審查摘要與 CI 驗證器。
- Validation boundary: PASS: artifacts/evidence/test-results/whynest-001-final-editorial.json -> exit_code=0 | PASS: artifacts/evidence/test-results/whynest-001-pytest.json -> exit_code=0 (61 tests) | PASS: artifacts/evidence/test-results/whynest-001-governance.json -> exit_code=0 | PASS: npm ci and npm run typecheck under Node 22.16.0 | PASS: Codex post_task governance smoke and rejection of stale hash, duplicate reviewer, failed comprehension, and score 84
- Next action: Deliver draft scripts in one GitHub PR for owner review. Film production and market validation are later work.
- PLAN reconciliation: `not_applicable`

<!-- memory_record_projection:review-log:a092652409fe250a23b102cf5f49e4730b04470cf901600c842720eacdd6ff28 -->
### Canonical memory checkpoint — 2026-12-01-CB2-private

- Writer: `governance_tools.memory_record`
- Record identity: `a092652409fe250a23b102cf5f49e4730b04470cf901600c842720eacdd6ff28`
- Commit binding: `18b2b54ed47ac69385e169bf278ffed4a79dca89` (bound)
- Record: Issue #36 的 CB2《猴爪》有聲圖片版已依 Owner 當次授權上傳 CluePause 供私人試看。獨立知情複核看得懂父母在門前的相反選擇，但父親握緊猴爪的動作僅呈現為伸手，手機字幕對比及實際聽感留待 Owner 看片。四位正式首讀均熟悉原作，正式首讀維持 HOLD。
- Validation boundary: 兩個 44.80 秒的 1080×1920 版本皆從頭至尾解碼成功，英文母片與同版英／繁中 SRT 各 15 段一致，另抽查 9 個時間點。重開 Studio 核對同片為私人、高畫質處理完成、兩個字幕及繁中標題說明已發布。製片與授權證據見 experiments/cluepause/classic-story-benchmark/cb2-private-review-20261201.md。
- Next action: 等待 Owner 觀看這支私人試片並回饋具體時間點，再判斷是否需改編、重剪或升級鏡頭。
- PLAN reconciliation: `not_applicable`

<!-- memory_record_projection:review-log:549814ef1fdd3c693c6975f2273684a29d0c8a2075af9836f0c930ca95676811 -->
### Canonical memory checkpoint — 2026-12-01-CB2-owner-recut

- Writer: `governance_tools.memory_record`
- Record identity: `549814ef1fdd3c693c6975f2273684a29d0c8a2075af9836f0c930ca95676811`
- Commit binding: `5c3c85cff903ffb42c75de39d233c4e1382fb3b4` (bound)
- Record: Owner 對本筆 commit 所記錄的私人舊版回饋「還是不太順 尤其是兒子回來那邊根本沒感覺」。舊版第一次門響就看到母親伸手，接著她說明門閂高度，父親緊接許第三願。返修在本機重剪：用餐桌敲擊及同一個兒子的母親呼喚建立辨識，再從門板切母親、門閂、父親與空街。繁中父親認屍的台詞同步釐清。
- Validation boundary: 舊版對照：33.23 秒敲門與伸手同時，37.44 秒父親許第三願。本機修訂的聲音及前後對照見 D:/story2video/artifacts/classic-story-benchmark/CB2-monkeys-paw/v2/owner-feedback.md 與同目錄 audio/audio-qa.json；對新版的 Owner 重看、完整影音盲看與市場反應均待驗。這筆 commit 指向 Owner 回饋的舊版交付紀錄。
- Next action: 以實際新版試看母親認出門外聲音的一刻，收 Owner 反應。
- PLAN reconciliation: `not_applicable`

<!-- memory_record_projection:review-log:321f84f7092d8d17ca16e457ea8d1a063228eccee2e3efac1c729bf2f30aa4dd -->
### Canonical memory checkpoint — 2026-12-01-CB2-v3-style

- Writer: `governance_tools.memory_record`
- Record identity: `321f84f7092d8d17ca16e457ea8d1a063228eccee2e3efac1c729bf2f30aa4dd`
- Commit binding: `5a9f28850aafdf3ecb105ec8b24a92e062c7a6d8` (bound)
- Record: 《猴爪》門前草圖版已私人存檔。Owner 指出風格偏離；返修用本集原寫實劇照對照父母、服裝、門與光線。寫實版已私人儲存並傳連結，HD、英繁字幕與標題說明、合成內容揭露及非兒童受眾均經 Studio 重開核對。Flow 0 點。
- Validation boundary: 影像：寫實母片 10883e03316c921f410cc728f574bc89c47aca7f36b99c74411e2502c7e81ec3，50.8 秒。FFmpeg 完整解碼兩個版本；1,524 幀精確定時，1,026 幀逐幀對應 V2，2,383 個 AAC 封包及 17+17 條字幕一致。已看成片抽格、兩端接鏡及門逐漸開啟的抽格，手腕仍有輕微跳位。Studio 計時抵達 0:51 / 0:51。uv sync --locked 及 uv run --locked pytest 通過 80 項（Git for Windows sh 在 PATH）；Node 22.16.0 npm ci 與 npm run typecheck 通過。
- Next action: 等待 Owner 對母親認出兒子及空街段落的首次觀感。
- PLAN reconciliation: `not_applicable`

<!-- memory_record_projection:review-log:efb9b364d93f052f6441fa4fc1aa8eefa770647b482aa7bf2cb5dd67b8726e87 -->
### Canonical memory checkpoint — 2026-12-02-CB2-Flow

- Writer: `governance_tools.memory_record`
- Record identity: `efb9b364d93f052f6441fa4fc1aa8eefa770647b482aa7bf2cb5dd67b8726e87`
- Commit binding: `724f46759a16f967feb038a34196ec42658809ef` (bound)
- Record: 依 Owner 指定於台北 00:01 後完成《猴爪》三鏡 Flow 重剪並交付 CluePause 私人影片。生成 4 次各 10 點，棄用雙門穿幫的第一個開門鏡，第二次補拍採用，總實扣 40／60 點。
- Validation boundary: Studio 重開核對私人、HD、合成內容揭露、非兒童與英繁手動字幕各 17 條。以每秒四格檢視來源及成片接點。母片 8cc7ef8966d554cc064b8b1a565a8ac1b1695a0c945e4a59ff3762022ffea523，50.8 秒，1524 幀、完整解碼、AAC 位元及封包時序一致。Flow 餘額 970→930。uv pytest 80 passed，Node 22.16.0 npm ci 和 typecheck 通過。
- Next action: 以 Owner 的首次手機看片回饋判斷動態鏡頭是否改善情緒與連戲。
- PLAN reconciliation: `not_applicable`
