param(
  [switch]$Force,
  [switch]$SkipSentencePiece,
  # Pinned Hugging Face revisions and verified SHA-256 hashes.
  [string]$OnnxBaseUrl = 'https://huggingface.co/onnx-community/paraphrase-multilingual-MiniLM-L12-v2-ONNX/resolve/d4c06bf0d7680171ac30042a1387e1fdb7a90021',
  [string]$SentencePieceUrl = 'https://huggingface.co/sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2/resolve/e8f8c211226b894fcb81acc59f3b34ba3efd5f42/sentencepiece.bpe.model',
  [ValidateRange(1, 10)][int]$MaxAttempts = 3,
  [ValidateRange(0, 300)][int]$RetryDelaySeconds = 5,
  [ValidateRange(1, 3600)][int]$TimeoutSeconds = 300
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$modelsDir = Join-Path $repoRoot 'assets/models'
if (-not (Test-Path -LiteralPath $modelsDir)) {
  New-Item -ItemType Directory -Path $modelsDir -Force | Out-Null
}

function Test-Sha256 {
  param(
    [Parameter(Mandatory = $true)][string]$Path,
    [Parameter(Mandatory = $true)][string]$Expected
  )

  if (-not (Test-Path -LiteralPath $Path)) {
    return $false
  }
  if ((Get-Item -LiteralPath $Path).PSIsContainer) {
    return $false
  }
  $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
  return $actual -ieq $Expected
}

function Get-RemoteFile {
  param(
    [Parameter(Mandatory = $true)][string]$Url,
    [Parameter(Mandatory = $true)][string]$Destination,
    [Parameter(Mandatory = $true)][string]$Sha256,
    [Parameter(Mandatory = $true)][string]$Label
  )

  if ((Test-Sha256 -Path $Destination -Expected $Sha256) -and -not $Force) {
    Write-Host "Already present and verified: $Label ($Destination)"
    return $true
  }
  if ((Test-Path -LiteralPath $Destination) -and -not $Force) {
    Write-Warning "Existing $Label does not match the expected SHA-256; re-downloading."
  }

  $temp = "$Destination.part"
  Write-Host "Downloading $Label..."
  try {
    $downloaded = $false
    $lastError = $null
    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
      try {
        if (Test-Path -LiteralPath $temp) {
          Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
        }
        Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $temp -TimeoutSec $TimeoutSeconds
        if (-not (Test-Path -LiteralPath $temp) -or ((Get-Item -LiteralPath $temp).Length -eq 0)) {
          throw 'Downloaded file is empty.'
        }
        $downloaded = $true
        break
      } catch {
        $lastError = $_.Exception.Message
        if ($attempt -lt $MaxAttempts) {
          Write-Warning "Attempt $attempt/$MaxAttempts failed for ${Label}: $lastError. Retrying in ${RetryDelaySeconds}s..."
          Start-Sleep -Seconds $RetryDelaySeconds
        }
      }
    }
    if (-not $downloaded) {
      throw "Download failed after $MaxAttempts attempt(s): $lastError"
    }
    if (-not (Test-Sha256 -Path $temp -Expected $Sha256)) {
      $actual = (Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash.ToLowerInvariant()
      throw "Checksum mismatch for $Label (expected $Sha256, got $actual)."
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
  -Sha256 '0029fce9c82365d8a2bf20e03a476e84785a872d8d423c8bac0fd0f350df88dc' `
  -Label 'quantized ONNX embedding model'

$tokenizerOk = Get-RemoteFile `
  -Url "$OnnxBaseUrl/tokenizer.json" `
  -Destination (Join-Path $modelsDir 'tokenizer.json') `
  -Sha256 'cad551d5600a84242d0973327029452a1e3672ba6313c2a3c3d69c4310e12719' `
  -Label 'XLM-R tokenizer.json'

if (-not $SkipSentencePiece) {
  # Optional reference asset for validation/debugging; runtime reads tokenizer.json.
  [void](Get-RemoteFile `
    -Url $SentencePieceUrl `
    -Destination (Join-Path $modelsDir 'sentencepiece.bpe.model') `
    -Sha256 'cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865' `
    -Label 'SentencePiece model (optional)')
}

if (-not $modelOk -or -not $tokenizerOk) {
  Write-Error 'Required embedding assets could not be downloaded. Driftline will keep using deterministic fallback until both files exist in assets/models/.'
  exit 1
}

Write-Host 'Embedding assets ready in assets/models/ (ignored by git).'
