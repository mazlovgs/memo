# V699 desktop OCR holdout

Run `python benchmarks/v699/ocr_holdout.py > results.json` with Pillow, NumPy,
Tesseract and local eng/deu/tur traineddata. No model is downloaded by the
script. The six new synthetic full-page examples are independent of prior
Alkmene and Registration fixture tuning. There are two repeats per candidate.
A known language hint is not automatic language identification. The simple
projection gutter method is an experiment for clean, separated columns only;
it is not enabled in the Android conversion path. CER/WER include reading order.

For a local RapidOCR or PaddleOCR adapter, provide `--adapters engines.json`.
JSON format: `{"rapidocr_local":["python", "/absolute/path/to/adapter.py"]}`.
The harness appends the image path and language (`eng`, `deu`, `tur`) to argv.
The adapter must print JSON with `text`, `model_id`, `model_sha256` (64 lower
case hex; for a multi-stage pipeline, hash a canonical manifest of all weights),
and optionally `regions`. No shell invocation. Model initialization is included
in subprocess timing; no warm Android performance claim. Adapters are supplied
by the local operator; no adapter is claimed to have been run here.

Candidate research: RapidOCR documents explicit local model configuration,
ONNX Runtime or other runtime backends and a Latin PP-OCRv5 mobile recognizer.
PaddleX lists `latin_PP-OCRv5_mobile_rec` as a Latin recognition model; compare
its matching detector and recognizer (model hashes, license, language coverage)
before evaluating newer v6 choices. A Paddle OCR model exported to two runtimes
is one model family, not two independent accuracy gains.

Official documentation reviewed 2027-01-01:
- https://rapidai.github.io/RapidOCRDocs/main/en/model_list/
- https://rapidai.github.io/RapidOCRDocs/v3.10.0/en/install_usage/rapidocr/how_to_use_offline_model/
- https://paddlepaddle.github.io/PaddleX/3.3/en/pipeline_usage/tutorials/ocr_pipelines/OCR.html

In the current environment RapidOCR, PaddleOCR and ONNX Runtime are absent;
package installation cannot resolve the package host. No new weights or runtime
were added to the APK. Independent real Android comparisons, model licenses,
ABI/16 KB compatibility and confidence calibration remain open.
