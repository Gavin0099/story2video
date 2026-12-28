param(
    [Parameter(Mandatory)][ValidateSet('Start','Finish','Verify','Localize','Inspect')][string]$Stage,
    [Parameter(Mandatory)][string]$Package,
    [Parameter(Mandatory)][long]$ChromeHwnd,
    [switch]$DuplicatesChecked
)
$ErrorActionPreference = 'Stop'
$helpers = 'D:/story2video/artifacts/science-shorts/why-11-20-32s/scheduled-studio'
. "$helpers/studio-ui.ps1"
$studioRoot = [Windows.Automation.AutomationElement]::FromHandle([IntPtr]$ChromeHwnd)
function Find-El([string]$Name,[string]$Kind='', [switch]$Exact) {
    $conditions=[Collections.Generic.List[Windows.Automation.Condition]]::new()
    if($Kind){
        $kindValue=[Windows.Automation.ControlType].GetField($Kind).GetValue($null)
        $conditions.Add([Windows.Automation.PropertyCondition]::new([Windows.Automation.AutomationElement]::ControlTypeProperty,$kindValue))
    }
    if($Exact){$conditions.Add([Windows.Automation.PropertyCondition]::new([Windows.Automation.AutomationElement]::NameProperty,$Name,[Windows.Automation.PropertyConditionFlags]::IgnoreCase))}
    $query=if($conditions.Count -gt 1){[Windows.Automation.AndCondition]::new($conditions.ToArray())}elseif($conditions.Count){$conditions[0]}else{[Windows.Automation.Condition]::TrueCondition}
    if($Exact){return $studioRoot.FindFirst('Descendants',$query)}
    $studioRoot.FindAll('Descendants',$query)|Where-Object {$_.Current.Name -match $Name}|Select-Object -First 1
}
if (!$studioRoot -or $studioRoot.Current.ClassName -ne 'Chrome_WidgetWin_1' -or
        (Get-Process -Id $studioRoot.Current.ProcessId).ProcessName -ne 'chrome') {
    throw 'The supplied HWND is not a Chrome window'
}
if ([PilotPicker]::GetForegroundWindow() -ne [IntPtr]$ChromeHwnd) {
    throw 'Activate the dedicated Studio window before invoking the adapter'
}
$packageFile = (Resolve-Path -LiteralPath $Package).Path
$entry = Get-Content -Raw -Encoding utf8 -LiteralPath $packageFile | ConvertFrom-Json
$Topic = $entry.episode_id
$scienceId = switch -Regex ($Topic) {
    '^D0[3-6]-C[123]$' { 'UCG_nXXBzgg54w2zhkZ33Row'; break }
    '^D0[3-6]-W[123]$' { 'UCJpx-XFeS91Vd26QokWAWOw'; break }
    default { throw 'Invalid batch episode ID' }
}
$brand = if ($Topic -match '^D0[3-6]-W[123]$') { 'WhyNest Lab' } else { 'CluePause' }
if ($entry.target_channel_id -cne $scienceId -or $entry.visibility -ine 'private' -or
        $entry.source_language -cne 'en-US' -or $entry.made_for_kids -isnot [bool] -or
        $entry.ai_disclosure -isnot [bool] -or !$entry.title_en -or !$entry.title_zh_Hant -or
        !$entry.description_en -or !$entry.description_zh_Hant) { throw 'Package is incomplete or mismatches the private channel assignment' }
function Confirm-Hash([string]$Path,[string]$Digest) {
    if ($Digest -notmatch '^[a-fA-F0-9]{64}$' -or ![IO.Path]::IsPathFullyQualified($Path) -or
        !(Test-Path -LiteralPath $Path -PathType Leaf) -or
        (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ine $Digest) { throw "Package digest mismatch: $Path" }
}
Confirm-Hash $entry.video_path $entry.sha256
foreach ($lane in @($entry.subtitle_files.en,$entry.subtitle_files.'zh-Hant')) { Confirm-Hash $lane.path $lane.sha256 }
$fileName = Split-Path $entry.video_path -Leaf
$bundle = Join-Path (Split-Path $PSScriptRoot) 'receipts'
New-Item -ItemType Directory -Force $bundle | Out-Null
$journal = Join-Path $bundle "studio-$Topic.json"
$packageHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $packageFile).Hash
function Save-Journal($Record) {
    $temp = "$journal.tmp"
    $Record | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $temp -Encoding utf8
    [IO.File]::Move($temp,$journal,$true)
}
function Read-Journal {
    $saved = Get-Content -Raw -LiteralPath $journal | ConvertFrom-Json
    if ($saved.episode -cne $Topic -or $saved.target_channel_id -cne $scienceId -or
        $saved.title -cne $entry.title_en -or $saved.digest -cne $entry.sha256 -or
        $saved.file -cne $fileName -or $saved.package_hash -cne $packageHash) {
        throw 'Studio journal does not match the supplied exact package'
    }
    return $saved
}
function Assert-Detail([string]$Id) {
    if ($Id -notmatch '^[a-zA-Z0-9_-]{11}$' -or (Address) -notmatch "^(https://)?studio\.youtube\.com/video/$Id/edit(\?|$)" -or
        !(Find-El $fileName 'Text' -Exact) -or
        !(Find-El "^https://(?:www\.)?youtube\.com/shorts/$Id$" 'Hyperlink')) {
        throw "Studio detail lost its episode binding: $Topic / $Id"
    }
}
function Open-Detail([string]$Id) {
    if ($Id -notmatch '^[a-zA-Z0-9_-]{11}$') { throw 'Invalid Studio video identifier' }
    if ((Address) -notmatch "^(https://)?studio\.youtube\.com/video/$Id/edit(\?|$)") {
        Visit "https://studio.youtube.com/video/$Id/edit"
    }
    Expect $fileName 'Text' 25 -Exact | Out-Null
    Assert-Detail $Id
}
function Assert-NoQuotaError {
    $limit = Elements | Where-Object { !$_.Current.IsOffscreen -and (Kind $_) -in @('ControlType.Text','ControlType.Window') -and
        $_.Current.Name -match '(?:已達|超過).*(?:每日|上傳).*(?:上限|數量)|(?:每日|當日).*上傳.*上限|daily upload limit' } | Select-Object -First 1
    if ($limit) { throw "Studio upload limit observed: $($limit.Current.Name)" }
}
if ((Address) -notmatch '^(https://)?studio\.youtube\.com/') { throw 'Dedicated Chrome window is outside YouTube Studio' }
& "$PSScriptRoot/$Stage.ps1"

