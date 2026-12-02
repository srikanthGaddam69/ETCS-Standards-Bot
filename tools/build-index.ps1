# Builds data\chunks.js from raw\*.txt (PDF text, pages split by form feed) and the Subset-026 summary docx.
param([string]$Sys = 'C:\Users\gaddams\OneDrive - Hitachi Group\Desktop\SEQ SPL VV REPORT REV.08\INPUTS\SYS')
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = Split-Path $PSScriptRoot -Parent
$docs = New-Object System.Collections.ArrayList
$chunks = New-Object System.Collections.ArrayList

function Add-Doc($name, $group, $pages) {
    $di = $docs.Count
    [void]$docs.Add([ordered]@{ n = $name; g = $group; pages = $pages.Count })
    for ($p = 0; $p -lt $pages.Count; $p++) {
        $paras = $pages[$p] -split "(\r?\n){2,}|(?<=\.)\r?\n(?=[A-Z0-9])" | ForEach-Object { ($_ -replace '\s+', ' ').Trim() } | Where-Object { $_.Length -gt 2 } |
            ForEach-Object {
                if ($_.Length -le 1300) { $_ } else {
                    $acc = ''
                    foreach ($s in ($_ -split '(?<=[.;:])\s+(?=[A-Z0-9a-z(])')) {
                        if ($acc.Length + $s.Length -gt 1000 -and $acc) { $acc; $acc = '' }
                        $acc = if ($acc) { "$acc $s" } else { $s }
                    }
                    if ($acc) { $acc }
                }
            }
        $buf = ''
        foreach ($t in $paras) {
            if ($buf.Length + $t.Length -gt 1100 -and $buf.Length -gt 0) { [void]$chunks.Add([ordered]@{ d = $di; p = $p + 1; t = $buf }); $buf = '' }
            $buf = if ($buf) { "$buf $t" } else { $t }
        }
        if ($buf.Length -gt 20) { [void]$chunks.Add([ordered]@{ d = $di; p = $p + 1; t = $buf }) }
    }
}

foreach ($f in Get-ChildItem "$root\raw" -Filter *.txt | Sort-Object Name) {
    $group, $name = $f.BaseName -split '__', 2
    $pages = ([IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)) -split "`f"
    if ($pages[-1].Trim() -eq '') { $pages = $pages[0..($pages.Count - 2)] }
    $textLen = ($pages | ForEach-Object { $_.Length } | Measure-Object -Sum).Sum
    if ($textLen -lt 2000) { Write-Warning "No extractable text (scanned?): $name"; continue }
    Add-Doc $name $group $pages
}

$docx = Join-Path $Sys 'Subset-026\Subset-026 Summary.docx'
if (Test-Path $docx) {
    $z = [IO.Compression.ZipFile]::OpenRead($docx)
    try {
        $e = $z.GetEntry('word/document.xml'); $sr = New-Object IO.StreamReader($e.Open())
        $xml = $sr.ReadToEnd(); $sr.Close()
    } finally { $z.Dispose() }
    $txt = [Net.WebUtility]::HtmlDecode(($xml -replace '</w:p>', "`n`n" -replace '<w:tab/>', ' ' -replace '<[^>]+>', ''))
    Add-Doc 'Subset-026 Summary (docx)' 'Subset-026' @($txt)
}

$out = Join-Path $root 'data'; New-Item -ItemType Directory -Force $out | Out-Null
$json = "window.DOCS=" + ($docs | ConvertTo-Json -Compress -Depth 4) + ";window.CHUNKS=" + ($chunks | ConvertTo-Json -Compress -Depth 4) + ";"
[IO.File]::WriteAllText("$out\chunks.js", $json, (New-Object Text.UTF8Encoding($false)))
"docs=$($docs.Count) chunks=$($chunks.Count) size=$([math]::Round((Get-Item "$out\chunks.js").Length/1MB,2)) MB"
