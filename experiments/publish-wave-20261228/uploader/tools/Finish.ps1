$record = Read-Journal
if ($record.stage -notin @('file selection starting','wizard draft')) { throw 'Use Verify after the irreversible save boundary' }
function Bound {
    if ((Address) -notmatch "^(https://)?studio\.youtube\.com/channel/$scienceId/videos/short.*[?&]d=ud" -or
        (!(Find-El $record.file 'Text' -Exact) -and !(Find-El $entry.title_en 'Text' -Exact))) { throw 'Wrong upload wizard' }
}
Bound
if (!(Find-El $record.file 'Text' -Exact)) { throw 'Media file does not match' }
$share = Expect '^https://(?:www\.)?youtube\.com/(shorts/|watch\?v=)[A-Za-z0-9_-]{11}$|^https://youtu\.be/[A-Za-z0-9_-]{11}$' 'Hyperlink'
$id = $share.Current.Name.Substring($share.Current.Name.Length-11)
if ($record.video_id -and $record.video_id -cne $id) { throw 'Video ID changed' }
$record.video_id = $id
$record.stage = 'wizard draft'
Save-Journal $record
Paste-Field (Find-El '^新增可描述影片內容的標題' 'Edit') $entry.title_en
Bound
$desc = Find-El '^向觀眾介紹你的影片' 'Edit'
try { Paste-Field $desc $entry.description_en } catch {
    $v = $desc.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value
    if (($v -replace '\s+', ' ').Trim() -cne ($entry.description_en -replace '\s+', ' ').Trim()) { throw }
}
Bound
$audienceLabel = if ($entry.made_for_kids) { '是，這是兒童專屬的影片' } else { '否，這不是兒童專屬的影片' }
$audience = Expect $audienceLabel 'RadioButton' -Exact
if (!(Selected $audience)) { Choose $audience }
if (!(Selected (Find-El $audienceLabel 'RadioButton' -Exact))) { throw 'Audience not saved' }
$advanced = Find-El '顯示進階設定' 'Button' -Exact
if ($advanced) { Click $advanced }
$aiLabel = if ($entry.ai_disclosure) { '^是，影片使用了 AI$' } else { '^否[，,].*(?:AI|合成|修改)' }
$ai = Expect $aiLabel 'RadioButton'
if (!(Selected $ai)) { Choose $ai }
if (!(Selected (Find-El $aiLabel 'RadioButton'))) { throw 'AI disclosure was not selected' }
$language = Find-El '影片語言 選取' 'Button' -Exact
if ($language) {
    Click $language
    Choose (Expect '英文（美國）' 'ListItem' -Exact)
}
Expect '影片語言 英文（美國）' 'Button' -Exact | Out-Null
Bound
Click (Expect '下一步' 'Button' -Exact)
foreach ($step in @('影片元素','檢查項目')) {
    Bound
    if (!(Selected (Expect $step 'TabItem' -Exact))) { throw "Wrong stage: $step" }
    Click (Expect '下一步' 'Button' -Exact)
}
Bound
$private = Expect '私人' 'RadioButton' -Exact
if (!(Selected $private)) { Choose $private }
if (!(Selected (Find-El '私人' 'RadioButton' -Exact))) { throw 'Private not selected' }
Bound
if ((Selected (Find-El '公開' 'RadioButton' -Exact)) -or (Selected (Find-El '不公開' 'RadioButton' -Exact))) { throw 'Non-private visibility selected' }
Assert-NoQuotaError
$record.stage = 'save pending'
Save-Journal $record
Click (Expect '儲存' 'Button' -Exact)
$record.stage = 'save clicked'
$record.visibility = 'private selected'
Save-Journal $record
$record | ConvertTo-Json


