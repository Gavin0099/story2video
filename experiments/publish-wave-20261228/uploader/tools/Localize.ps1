$record = Read-Journal
$id = $record.video_id
if ($id -notmatch '^[A-Za-z0-9_-]{11}$' -or $record.visibility -ne 'private') { throw 'Private upload record required' }
function Assert-Translation {
    if ((Address) -notmatch "^(https://)?studio\.youtube\.com/video/$id/translations(\?|$)") { throw 'Wrong video translation page' }
}
function Lane([string]$Language,[string]$Column) {
    Assert-Translation
    $cell = Find-El $Language 'DataItem' -Exact
    if (!$cell) { return $null }
    $row = [System.Windows.Automation.TreeWalker]::ControlViewWalker.GetParent($cell)
    $row.FindAll('Children',[System.Windows.Automation.Condition]::TrueCondition) |
        Where-Object { $_.Current.ClassName -match "tablecell-$Column " } | Select-Object -First 1
}
function Hover-Actions($cell) {
    if (!$cell -or $cell.Current.IsOffscreen) { throw 'Studio cell is unavailable' }
    $bounds = $cell.Current.BoundingRectangle
    [Windows.Forms.Cursor]::Position = [Drawing.Point]::new([int]($bounds.X+104),[int]($bounds.Y+$bounds.Height/2))
    Start-Sleep -Milliseconds 220
    $cell.FindAll('Descendants',[System.Windows.Automation.Condition]::TrueCondition)
}
function Ensure-Language([string]$Language) {
    if (!(Lane $Language 'captions')) {
        Assert-Translation
        Click (Expect '新增語言' 'Button' -Exact)
        Choose (Expect $Language 'ListItem' -Exact)
    }
}
function Upload-Track([string]$Language,$file,[string]$Dialog) {
    [Windows.Forms.Cursor]::Position = [Drawing.Point]::new(286,270)
    Start-Sleep -Milliseconds 450
    $cell = Lane $Language 'captions'
    if ($cell.Current.Name -match '^已發布' -and $cell.Current.Name -notmatch '自動產生') { return }
    $actions = Hover-Actions $cell
    $add = $actions | Where-Object { $_.Current.AutomationId -eq 'captions-add' } | Select-Object -First 1
    if ($add) {
        Click $add
        Click (Expect '^上傳檔案 字幕' 'Button')
    } else {
        $clone = $actions | Where-Object {
            $_.Current.AutomationId -eq 'captions-edit' -and $_.Current.Name -eq '複製並編輯'
        } | Select-Object -First 1
        if (!$clone) { throw "Manual caption insertion unavailable for $Language" }
        Click $clone
        $editor = Expect $Dialog 'Window' -Exact
        $menu = $editor.FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition) |
            Where-Object { $_.Current.AutomationId -eq 'more-actions-menu' } | Select-Object -First 1
        Click $menu
        Choose (Expect '上傳檔案' 'ListItem' -Exact)
    }
    Assert-Translation
    if (!(Find-El $Dialog 'Window' -Exact) -or !(Selected (Find-El '包含時間碼' 'RadioButton' -Exact))) { throw 'Caption dialog mismatch' }
    Click (Expect '繼續' 'Button' -Exact)
    Expect '開啟' 'Window' -Exact | Out-Null
    Select-PilotFile $file.path $file.sha256
    Expect '字幕時間軸' 'Text' -Exact | Out-Null
    Assert-Translation
    if (!(Find-El $Dialog 'Window' -Exact)) { throw 'Caption dialog changed' }
    Click (Expect '發布' 'Button' -Exact)
    $end = (Get-Date).AddSeconds(15)
    while ((Get-Date) -lt $end -and (Find-El $Dialog 'Window' -Exact)) { Start-Sleep -Milliseconds 350 }
    [Windows.Forms.Cursor]::Position = [Drawing.Point]::new(286,270)
    Start-Sleep -Milliseconds 650
    if ((Lane $Language 'captions').Current.Name -notmatch '^已發布' -or (Lane $Language 'captions').Current.Name -match '自動產生') { throw 'Caption publication not read back' }
}

if ((Address) -notmatch "^(https://)?studio\.youtube\.com/video/$id/translations(\?|$)") { Visit "https://studio.youtube.com/video/$id/translations" }
Expect '新增語言' 'Button' -Exact | Out-Null
Assert-Translation
Ensure-Language '中文（繁體）'
Upload-Track '中文（繁體）' $entry.subtitle_files.'zh-Hant' '中文（繁體）字幕'
$meta = Lane '中文（繁體）' 'metadata'
if ($meta.Current.Name -notmatch '^已發布') {
    $add = Hover-Actions $meta | Where-Object {$_.Current.AutomationId -eq 'metadata-add'} | Select-Object -First 1
    Click $add
    Expect '^翻譯內容' 'Text' | Out-Null
    Assert-Translation
    Paste-Field (Expect '標題 *' 'Edit' -Exact) $entry.title_zh_Hant
    $description = Elements | Where-Object { (Kind $_) -eq 'ControlType.Edit' -and $_.Current.Name -eq '說明' -and $_.Current.IsEnabled } | Select-Object -First 1
    try { Paste-Field $description $entry.description_zh_Hant } catch {
        $v = $description.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value
        if (($v -replace '\s+', ' ').Trim() -cne ($entry.description_zh_Hant -replace '\s+', ' ').Trim()) { throw }
    }
    Assert-Translation
    Click (Expect '發布' 'Button' -Exact)
}
Ensure-Language '英文'
Upload-Track '英文' $entry.subtitle_files.en '英文字幕'
Open-Detail $id
Expect '私人' 'Text' 15 -Exact | Out-Null
Visit "https://studio.youtube.com/video/$id/translations"
Expect '新增語言' 'Button' -Exact | Out-Null
Assert-Translation
[Windows.Forms.Cursor]::Position = [Drawing.Point]::new(286,270)
Start-Sleep -Milliseconds 650
$receipt = [ordered]@{topic=$Topic;id=$id;zh_caption=(Lane '中文（繁體）' 'captions').Current.Name;zh_metadata=(Lane '中文（繁體）' 'metadata').Current.Name;en_caption=(Lane '英文' 'captions').Current.Name}
if ($receipt.zh_caption -notmatch '^已發布' -or $receipt.zh_caption -match '自動產生' -or
    $receipt.en_caption -notmatch '^已發布' -or $receipt.en_caption -match '自動產生' -or
    $receipt.zh_metadata -notmatch '^已發布') { throw 'Reopened Studio language rows did not verify both manually uploaded tracks and translated metadata' }
$receipt.verified_at=[DateTimeOffset]::Now.ToString('o')
$receipt | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $bundle "studio-$Topic-localization.json") -Encoding utf8
$receipt | ConvertTo-Json


