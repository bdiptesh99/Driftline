# On-device embedding model assets

Model binaries are **not committed**. Fetch the quantized multilingual MiniLM
model and matching XLM-RoBERTa tokenizer into this directory with:

```powershell
pwsh -File scripts/fetch_embedding_model.ps1
```

Expected files (all ignored by Git):

- `multilingual_minilm_l12_qint8.onnx`
- `tokenizer.json`
- `sentencepiece.bpe.model` (if provided by the source)

When these files (or the ONNX Runtime platform implementation) are unavailable,
Driftline falls back to the deterministic local embeddings adapter. No network
call is made at runtime.
