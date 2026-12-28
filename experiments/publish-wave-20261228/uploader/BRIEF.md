# UPLOAD-01/02 實作簡報（Codex）

目標：讓 `artifacts/publish-wave-20261228/{whynest,cluepause}-upload-packs.json` 的 24 支影片，能交給 2026-12-24 已成功上傳 4 支私人影片的 Studio 工具（`artifacts/ir-20261223/studio/tools/`）使用。本次只做本機轉接與演練。

硬性邊界
- 不開瀏覽器、不連網、不上傳、不公開、不讀取任何 cookie／token／憑證。
- 只能在 `experiments/publish-wave-20261228/uploader/` 新增檔案。不改 BRIEF.md、不改 artifacts 內既有檔案、不改 src/、video/、PLAN.md、memory/。不 commit、不 push。

交付
1. `titles_zh.json`：24 個影片 ID 對應的繁中標題草稿（台灣用語、自然、不劇透解答、100 字元內、結尾 ` #Shorts`）。依各片 EN 標題及繁中字幕撰寫。
2. `build_packages.py`（只用標準函式庫）：`python -X utf8 build_packages.py --out <dir> [--only D03-W1 ...]`。輸出 `<ID>.json`，欄位格式同 `artifacts/ir-20261223/studio/packages/WNL-IR01.json`。
   - W 片用頻道 `UCJpx-XFeS91Vd26QokWAWOw`，C 片用 `UCG_nXXBzgg54w2zhkZ33Row`。
   - `visibility` 固定 `private`，沒有任何參數可以改。`source_language` 為 `en-US`；兒童受眾與 AI 揭露由發布包的明確值轉成 bool，遇到其他值就報錯。
   - `description_en_zh` 要拆成 `description_en` 與 `description_zh_Hant`，hashtag 保留在兩者。拆不出明確的兩段就報錯，不可猜。
   - 重算 MP4 與兩份 SRT 的 SHA-256。MP4 與發布包記載不符就報錯。兩個發布包的欄位名稱不同，請實際讀檔處理。
   - 防重複：讀取 `--ledger`（預設為本目錄 `ledger.json`，不存在視為空），已有 video_id 或未完成狀態的 ID 拒絕輸出。任一片失敗時整批不得留下部分輸出，並以非零碼結束。
3. `tools/`：把 `artifacts/ir-20261223/studio/tools/*.ps1` 複製過來，只做必要修改：允許 ID `^D0[3-6]-[WC][123]$` 並對應正確頻道與品牌；`Start.ps1` 內判斷 probe 頻道的邏輯同步更新；收據寫到本目錄 `receipts/`。保留所有既有防護（雜湊、頻道網址、視窗、重複、每日上限、私人確認）。不要執行這些腳本，只用 PowerShell Parser 檢查語法。
4. `test_build_packages.py`（標準 `unittest`，用暫存 fixture）：涵蓋正常、雜湊不符、固定 private、頻道對應、重複拒絕、整批失敗不留檔、描述無法拆分。
5. `README.md`：短文，寫用法、已驗證與未驗證。如實寫明沒有實際上傳。

驗收命令（請自行執行並回報輸出）
- `python -X utf8 -m unittest discover -s experiments/publish-wave-20261228/uploader -v`
- `python -X utf8 experiments/publish-wave-20261228/uploader/build_packages.py --out experiments/publish-wave-20261228/uploader/packages` 須產生 24 份。
