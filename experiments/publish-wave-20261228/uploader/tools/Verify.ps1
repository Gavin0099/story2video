$record = Read-Journal
$id = $record.video_id
if ($record.stage -in @('save pending','save clicked') -and
    (Address) -match "^(https://)?studio\.youtube\.com/channel/$scienceId/videos/short.*[?&]d=ud") {
    $deadline = (Get-Date).AddSeconds(45)
    do {
        $window = Find-El '^(影片處理中|影片已上傳|影片已發布)$' 'Window'
        if ($window) {
            $controls = $window.FindAll('Descendants',[System.Windows.Automation.Condition]::TrueCondition)
            if (!($controls | Where-Object { $_.Current.Name -ceq $entry.title_en })) {
                throw 'Upload confirmation belongs to a different episode'
            }
            $dismiss = $controls | Where-Object {
                $_.Current.Name -ceq '關閉' -and (Kind $_) -eq 'ControlType.Button' -and
                    $_.Current.IsEnabled -and !$_.Current.IsOffscreen
            } | Select-Object -First 1
            if ($dismiss) {
                Click $dismiss
                Start-Sleep -Milliseconds 850
                break
            }
        }
        Start-Sleep -Milliseconds 450
    } while ((Get-Date) -lt $deadline -and (Address) -match '[?&]d=ud')
    if ((Address) -match '[?&]d=ud') { throw 'Studio has not yet closed the committed upload dialog' }
}
Open-Detail $id
$title = Find-El '^新增可描述影片內容的標題' 'Edit'
if (!$title -or $title.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value -cne $entry.title_en) {
    throw 'Saved title does not match the release package'
}
if ($record.stage -in @('save pending','save clicked') -or $record.stage -eq 'verified private') {
    Expect '私人' 'Text' 45 -Exact | Out-Null
    if (Find-El '公開' 'Text' -Exact) { throw 'Unexpected public visibility' }
    $record | Add-Member -NotePropertyName verified_at -NotePropertyValue ([DateTimeOffset]::Now.ToString('o')) -Force
    $record | Add-Member -NotePropertyName studio_url -NotePropertyValue "https://studio.youtube.com/video/$id/edit" -Force
    $record.visibility = 'private'
    $record.stage = 'verified private'
    Save-Journal $record
    $record | ConvertTo-Json
    return
}

throw 'Private upload was not in a saved stage'

