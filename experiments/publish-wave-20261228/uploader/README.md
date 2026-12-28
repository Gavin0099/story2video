# 離線私人上傳包

在 repository 根目錄執行：

```text
python -X utf8 experiments/publish-wave-20261228/uploader/build_packages.py --out experiments/publish-wave-20261228/uploader/packages
python -X utf8 experiments/publish-wave-20261228/uploader/build_packages.py --out experiments/publish-wave-20261228/uploader/other-packages --only D03-W1 D03-C1
```

預設讀取本目錄 `ledger.json`，亦可用 `--ledger` 指定；不存在視為空。格式為紀錄陣列（或以 ID 為鍵的物件），每筆需 `episode_id`（或 `id`／`episode`）及 `status`（或 `stage`）；已有 `video_id` 或尚未完成的紀錄會阻擋。輸出不覆寫既有檔案。收據由 Studio 腳本寫入 `receipts/`；使用者須依實際收據維護 ledger，兩者不會自動同步。

驗證範圍：本機 unittest、實際來源雜湊及 PowerShell parser 語法檢查；請以執行結果為準。未驗證 Studio UI、頻道狀態或端到端操作，沒有實際上傳；繁中標題為待審草稿，發布與上傳仍需另行授權。
