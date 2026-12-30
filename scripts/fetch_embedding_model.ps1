param(
  [switch]$Force,
  [switch]$SkipSentencePiece,
  [string]$OnnxBaseUrl = 'https://huggingface.co/onnx-community/paraphrase-multilingual-MiniLM-L12-v2-ONNX/resolve/main',
  [string]$SentencePieceUrl = 'https://huggingface.co/sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2/resolve/main/sentencepiece.bpe.model'
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$modelsDir = Join-Path $repoRoot 'assets/models'
if (-not (Test-Path -LiteralPath $modelsDir)) {
  New-Item -ItemType Directory -Path $modelsDir -Force | Out-Null
}

function Get-RemoteFile {
  param(
    [Parameter(Mandatory = $true)][string]$Url,
    [Parameter(Mandatory = $true)][string]$Destination,
    [Parameter(Mandatory = $true)][string]$Label
  )

  if ((Test-Path -LiteralPath $Destination) -and ((Get-Item -LiteralPath $Destination).Length -gt 0) -and -not $Force) {
    Write-Host "Already present: $Label ($Destination)"
    return $true
  }

  $temp = "$Destination.part"
  Write-Host "Downloading $Label..."
  try {
    Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $temp
    if (-not (Test-Path -LiteralPath $temp) -or ((Get-Item -LiteralPath $temp).Length -eq 0)) {
      throw "Downloaded file is empty."
    }
    if (Test-Path -LiteralPath $Destination) {
      Remove-Item -LiteralPath $Destination -Force
    }
    Move-Item -LiteralPath $temp -Destination $Destination -Force
    $sizeMb = [math]::Round((Get-Item -LiteralPath $Destination).Length / 1MB, 1)
    Write-Host "Saved $Label ($sizeMb MB) -> $Destination"
    return $true
  } catch {
    if (Test-Path -LiteralPath $temp) {
      Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    }
    Write-Warning "Could not download $Label from $Url : $($_.Exception.Message)"
    return $false
  }
}

$modelOk = Get-RemoteFile `
  -Url "$OnnxBaseUrl/onnx/model_quantized.onnx" `
  -Destination (Join-Path $modelsDir 'multilingual_minilm_l12_qint8.onnx') `
  -Label 'quantized ONNX embedding model'

$tokenizerOk = Get-RemoteFile `
  -Url "$OnnxBaseUrl/tokenizer.json" `
  -Destination (Join-Path $modelsDir 'tokenizer.json') `
  -Label 'XLM-R tokenizer.json'

if (-not $SkipSentencePiece) {
  # Optional reference asset for validation/debugging; runtime reads tokenizer.json.
  [void](Get-RemoteFile `
    -Url $SentencePieceUrl `
    -Destination (Join-Path $modelsDir 'sentencepiece.bpe.model') `
    -Label 'SentencePiece model (optional)')
}

if (-not $modelOk -or -not $tokenizerOk) {
  Write-Error 'Required embedding assets could not be downloaded. Driftline will keep using deterministic fallback until both files exist in assets/models/.'
  exit 1
}

Write-Host 'Embedding assets ready in assets/models/ (ignored by git).'
