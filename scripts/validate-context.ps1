[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$ProjectPath,
    [string[]]$RenamedFrom = @()
)

$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path -LiteralPath $ProjectPath).Path
$contextRoot = Join-Path $projectRoot '.context'
$agentsPath = Join-Path $projectRoot 'AGENTS.md'
$errors = [System.Collections.Generic.List[string]]::new()

foreach ($required in @('README.md', 'STATUS.md')) {
    if (-not (Test-Path -LiteralPath (Join-Path $contextRoot $required) -PathType Leaf)) {
        $errors.Add("Missing required file: .context/$required")
    }
}
if (-not (Test-Path -LiteralPath $agentsPath -PathType Leaf)) {
    $errors.Add('Missing root AGENTS.md')
}
if ($errors.Count -gt 0) {
    $errors | ForEach-Object { Write-Error $_ -ErrorAction Continue }
    exit 1
}

$contextReadmePath = Join-Path $contextRoot 'README.md'
$agentsText = Get-Content -LiteralPath $agentsPath -Raw
foreach ($route in @('.context/README.md', '.context/STATUS.md')) {
    if ($agentsText.IndexOf($route, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) {
        $errors.Add("AGENTS.md is missing the expected route: $route")
    }
}

$contextFiles = @(Get-ChildItem -LiteralPath $contextRoot -Recurse -File -Filter '*.md')
$contextRelative = @($contextFiles | ForEach-Object {
    [System.IO.Path]::GetRelativePath($contextRoot, $_.FullName).Replace('\', '/')
})
$readmeText = Get-Content -LiteralPath $contextReadmePath -Raw
$indexMatch = [regex]::Match($readmeText, '(?s)## Document Responsibilities\s*(.*?)(?=^## |\z)', [System.Text.RegularExpressions.RegexOptions]::Multiline)
if (-not $indexMatch.Success) {
    $errors.Add('The context README has no ## Document Responsibilities index.')
} else {
    $indexed = [System.Collections.Generic.List[string]]::new()
    foreach ($row in [regex]::Matches($indexMatch.Groups[1].Value, '(?m)^\|\s*([^|]+)\|')) {
        $cell = $row.Groups[1].Value.Trim()
        if ($cell -match '^:?-{2,}:?$' -or $cell -eq 'Document') { continue }
        if ($cell -match '^\[[^\]]+\]\(([^)#]+)(?:#[^)]+)?\)$') {
            $cell = $Matches[1]
        } else {
            $cell = $cell.Trim('`', ' ')
        }
        if ($cell -match '\.md$') { $indexed.Add($cell.Replace('\', '/')) }
    }
    foreach ($group in ($indexed | Group-Object)) {
        if ($group.Count -gt 1) { $errors.Add("README index contains a duplicate entry: $($group.Name)") }
    }
    foreach ($path in $contextRelative) {
        if ($path -cnotin $indexed) { $errors.Add("Context file is not registered in the README index: $path") }
    }
    foreach ($path in $indexed) {
        if ($path -cnotin $contextRelative) { $errors.Add("README index points to a missing context file: $path") }
    }
}

$markdownFiles = @(Get-ChildItem -LiteralPath $projectRoot -Recurse -File -Filter '*.md' |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' -and $_.FullName -notmatch '[\\/]dist[\\/]' })
foreach ($file in $markdownFiles) {
    $text = Get-Content -LiteralPath $file.FullName -Raw
    $withoutCode = [regex]::Replace($text, '(?ms)^\s*(`{3,}|~{3,}).*?^\s*\1\s*$', '')
    foreach ($link in [regex]::Matches($withoutCode, '!?(?:\[[^\]]*\])\(([^)]+)\)')) {
        $target = $link.Groups[1].Value.Trim().Trim('<', '>')
        if ($target -match '^(?:[A-Za-z][A-Za-z0-9+.-]*:|//)') { continue }
        $target = ($target -split '\s+', 2)[0]
        $parts = $target.Split('#', 2)
        $relativePath = [System.Uri]::UnescapeDataString($parts[0])
        $linkPath = if ($relativePath) {
            [System.IO.Path]::GetFullPath((Join-Path $file.DirectoryName $relativePath))
        } else {
            $file.FullName
        }
        if (-not (Test-Path -LiteralPath $linkPath -PathType Leaf)) {
            $errors.Add("Broken local link in $($file.FullName): $target")
            continue
        }
        if ($parts.Count -gt 1 -and $parts[1]) {
            $linkedText = Get-Content -LiteralPath $linkPath -Raw
            $headings = @{}
            foreach ($heading in [regex]::Matches($linkedText, '(?m)^#{1,6}\s+(.+?)\s*#*\s*$')) {
                $slug = $heading.Groups[1].Value.ToLowerInvariant()
                $slug = [regex]::Replace($slug, '[^\p{L}\p{N}_\- ]', '').Trim().Replace(' ', '-')
                $headings[$slug] = $true
            }
            $anchor = [System.Uri]::UnescapeDataString($parts[1])
            if (-not $headings.ContainsKey($anchor)) {
                $errors.Add("Broken local heading link in $($file.FullName): $target")
            }
        }
    }
}

if ($RenamedFrom.Count -gt 0) {
    $textFiles = @(Get-ChildItem -LiteralPath $projectRoot -Recurse -File |
        Where-Object {
            $_.FullName -notmatch '[\\/]\.git[\\/]' -and
            $_.FullName -notmatch '[\\/]dist[\\/]' -and
            $_.Extension -in @('.md', '.txt', '.ps1', '.yml', '.yaml', '.json', '.toml')
        })
    foreach ($oldName in $RenamedFrom) {
        foreach ($file in $textFiles) {
            $content = Get-Content -LiteralPath $file.FullName -Raw
            if ($content.IndexOf($oldName, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 -and
                $file.FullName -notmatch '[\\/]CHANGELOG\.md$' -and $file.FullName -notmatch '[\\/]archive[\\/]') {
                $errors.Add("Old name '$oldName' remains in active file: $($file.FullName)")
            }
        }
    }
}

if ($errors.Count -gt 0) {
    $errors | ForEach-Object { Write-Error $_ -ErrorAction Continue }
    exit 1
}

Write-Output "PASS: required files, README index ($($contextFiles.Count) documents), local links, and AGENTS routing in $projectRoot"
if ($RenamedFrom.Count -gt 0) {
    Write-Output "PASS: no stale references to renamed file names: $($RenamedFrom -join ', ')"
}
