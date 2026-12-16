param(
  [Parameter(Mandatory=$true)]
  [string]$NewItemsJsonPath,
  [string]$CommitMessage = "Update board items"
)

$ErrorActionPreference = "Stop"
$boardDir = Split-Path -Parent $PSScriptRoot
$itemsFile = Join-Path $boardDir "data\items.json"

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$existing = [System.IO.File]::ReadAllText($itemsFile, $utf8NoBom) | ConvertFrom-Json
$incoming = [System.IO.File]::ReadAllText($NewItemsJsonPath, $utf8NoBom) | ConvertFrom-Json

if ($incoming -isnot [System.Array]) {
  $incoming = @($incoming)
}

$byId = @{}
foreach ($item in $existing.items) {
  $byId[$item.id] = $item
}
foreach ($item in $incoming) {
  $byId[$item.id] = $item
}

$merged = $byId.Values | Sort-Object -Property @{Expression={$_.date}; Descending=$true}, @{Expression={if ($_.favorite) { 0 } else { 1 }}; Ascending=$true}, @{Expression={$_.kind}; Ascending=$true}, @{Expression={[int]$_.order}; Ascending=$true}

$payload = [ordered]@{
  updatedAt = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK")
  items = @($merged)
}

$jsonText = $payload | ConvertTo-Json -Depth 6
[System.IO.File]::WriteAllText($itemsFile, $jsonText, $utf8NoBom)

Push-Location $boardDir
try {
  git add data/items.json images/
  $status = git status --porcelain
  if ($status) {
    git commit -m $CommitMessage
    git push origin main
    Write-Output "Published: $CommitMessage"
  } else {
    Write-Output "No changes to publish."
  }
} finally {
  Pop-Location
}
