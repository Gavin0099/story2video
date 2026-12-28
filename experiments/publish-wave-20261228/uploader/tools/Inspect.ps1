$record = Read-Journal
$id = $record.video_id
if ($record.visibility -ne 'private' -or $record.stage -ne 'verified private') { throw 'Verified private upload required' }
Open-Detail $id
$title = Find-El '^新增可描述影片內容的標題' 'Edit'
if (!$title -or $title.GetCurrentPattern([Windows.Automation.ValuePattern]::Pattern).Current.Value -cne $entry.title_en) {
    throw 'Saved source title does not match the package'
}
if (!(Find-El '私人' 'Text' -Exact)) { throw 'Private visibility unavailable in reopened details' }

function Read-SelectedPair([string]$Yes,[string]$No,[bool]$Expected) {
    $yesControl = Find-El $Yes 'RadioButton'
    $noControl = Find-El $No 'RadioButton'
    $yesChecked = [bool](Selected $yesControl)
    $noChecked = [bool](Selected $noControl)
    if ($yesChecked -eq $noChecked) { return @{status='UNKNOWN';expected=$Expected} }
    $status = if ($yesChecked -eq $Expected) { 'PASS' } else { 'MISMATCH' }
    $label = if ($yesChecked) { $yesControl.Current.Name } else { $noControl.Current.Name }
    @{status=$status; expected=$Expected; observed=$yesChecked; label=$label}
}

$receipt = [ordered]@{
    episode=$Topic; video_id=$id; target_channel_id=$scienceId
    observed_at=[DateTimeOffset]::Now.ToString('o'); studio_url="https://studio.youtube.com/video/$id/edit"
    visibility='private'; source_title=$entry.title_en
    hd=@{status='UNKNOWN'}
    source_language=@{status='UNKNOWN';expected=$entry.source_language}
    made_for_kids=@{status='UNKNOWN';expected=$entry.made_for_kids}
    ai_disclosure=@{status='UNKNOWN';expected=$entry.ai_disclosure}
    full_online_playback=@{status='UNKNOWN';reason='Player was not started for this inspection'}
    inspection_issues=[Collections.Generic.List[string]]::new()
}
try {
    $hd = Find-El '高畫質處理完成' 'Image' -Exact
    if ($hd) { $receipt.hd = @{status='PASS';label=$hd.Current.Name} }
    else {
        $processing = Find-El '高畫質.*處理中|處理中.*高畫質' 'Image'
        if ($processing) { $receipt.hd = @{status='PENDING';label=$processing.Current.Name} }
    }
} catch { $receipt.inspection_issues.Add("HD: $($_.Exception.Message)") }
try {
    $receipt.made_for_kids = Read-SelectedPair '^是，這是兒童專屬的影片$' '^否，這不是兒童專屬的影片$' $entry.made_for_kids
} catch { $receipt.inspection_issues.Add("Audience: $($_.Exception.Message)") }
try {
    Assert-Detail $id
    $advanced = Find-El '^(顯示進階設定|顯示更多|Show more)$' 'Button'
    if ($advanced -and $advanced.Current.IsEnabled) { Click $advanced }
    Assert-Detail $id
} catch { $receipt.inspection_issues.Add("Advanced section: $($_.Exception.Message)") }
try {
    $language = Find-El '^影片語言' 'Button'
    if ($language) {
        $label = $language.Current.Name
        $status = if ($label -match '^影片語言\s+英文（美國）$') { 'PASS' } elseif ($label -match '^影片語言\s+\S') { 'MISMATCH' } else { 'UNKNOWN' }
        $receipt.source_language = @{status=$status;expected=$entry.source_language;label=$label}
    }
} catch { $receipt.inspection_issues.Add("Language: $($_.Exception.Message)") }
try {
    $receipt.ai_disclosure = Read-SelectedPair '^是，影片使用了 AI$' '^否[，,].*(?:AI|合成|修改)' $entry.ai_disclosure
} catch { $receipt.inspection_issues.Add("AI disclosure: $($_.Exception.Message)") }
Assert-Detail $id
$receipt | ConvertTo-Json -Depth 5

