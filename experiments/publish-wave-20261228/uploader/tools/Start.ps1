if (!$DuplicatesChecked) { throw 'Confirm all channel content pages for duplicates and drafts before using -DuplicatesChecked' }
function In-TargetContent {
    if ((Address) -notmatch "^(https://)?studio\.youtube\.com/channel/$scienceId/videos/short(?:[/?]|$)") {
        throw "Wrong Studio Shorts channel for $brand"
    }
    $probeChannel=if($Topic -match '^D0[3-6]-W[123]$'){'why'}else{'clue'}
    $probe=Get-Content -Raw -Encoding utf8 (Join-Path (Split-Path $PSScriptRoot) "window-$probeChannel.json") | ConvertFrom-Json
    if($probe.hwnd -ne $ChromeHwnd -or $probe.channel_id -cne $scienceId -or $probe.brand -cne $brand -or $Topic -in $probe.possible_existing){throw 'Missing owned-window duplicate and identity check'}
}
In-TargetContent
Assert-NoQuotaError
if (Test-Path -LiteralPath $journal) { throw 'A previous attempt is journaled. Resume on the existing upload or recover its ID from Studio.' }
if ((Find-El $entry.title_zh_Hant 'Hyperlink' -Exact) -or (Find-El $entry.title_en 'Hyperlink' -Exact)) {
    throw 'An exact existing title may already be uploaded'
}
if ((Address) -match '[?&]d=ud' -or (Find-El '選取檔案' 'Button' -Exact)) { throw 'An upload dialog is already open' }
$upload = Find-El '上傳影片' 'Button' -Exact
if (!$upload -or $upload.Current.IsOffscreen) {
    Click (Expect '建立' 'Button' -Exact)
    $upload = Expect '上傳影片' 'MenuItem' -Exact
}
In-TargetContent
Click $upload
Assert-NoQuotaError
Click (Expect '選取檔案' 'Button' -Exact)
Expect '開啟' 'Window' -Exact | Out-Null
In-TargetContent
$pending = [ordered]@{
    episode=$Topic; title=$entry.title_en; target_channel_id=$scienceId; file=$fileName
    video_id=$null; visibility='unknown'; stage='file selection starting'; digest=$entry.sha256
    package_hash=$packageHash; started_at=[DateTimeOffset]::Now.ToString('o')
}
Save-Journal $pending
Select-PilotFile $entry.video_path $entry.sha256
$until = (Get-Date).AddSeconds(35)
do {
    Assert-NoQuotaError
    $share = Find-El '^https://(?:www\.)?youtube\.com/(shorts/|watch\?v=)[A-Za-z0-9_-]{11}$|^https://youtu\.be/[A-Za-z0-9_-]{11}$' 'Hyperlink'
    $fileLabel = Find-El $fileName 'Text' -Exact
    if ($share -and $fileLabel) { break }
    Start-Sleep -Milliseconds 400
} while ((Get-Date) -lt $until)
if (!$share -or !$fileLabel) { throw 'Draft ID or matching filename was unavailable; preserve journal and recover in Studio' }
$pending.video_id = $share.Current.Name.Substring($share.Current.Name.Length-11)
$pending.stage = 'wizard draft'
Save-Journal $pending
$pending | ConvertTo-Json

