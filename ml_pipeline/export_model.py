"""
تصدير نموذج BiLSTM المدرّب إلى صيغة ONNX مع ملف البيانات الوصفية model_meta.json
لتشغيله أوفلاين داخل تطبيق Flutter.
"""

from __future__ import annotations

import argparse
import inspect
import json
import sys
from pathlib import Path
from typing import Dict, List, Tuple

import joblib
import numpy as np
import torch
import torch.nn as nn

CURRENT_DIR = Path(__file__).resolve().parent
if str(CURRENT_DIR) not in sys.path:
    sys.path.insert(0, str(CURRENT_DIR))

from model_utils import BiLSTMSignClassifier, standardize_sequences  # noqa: E402


class BiLSTMOnnxWrapper(nn.Module):
    """غلاف لتصدير BiLSTMSignClassifier مع إخراج الاحتمالات (probs) عبر Softmax."""

    def __init__(self, base_model: BiLSTMSignClassifier) -> None:
        super().__init__()
        self.base_model = base_model

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        logits = self.base_model(x)
        return torch.softmax(logits, dim=1)


def resolve_model_path(models_dir: Path, explicit_path: Path | None) -> Path:
    if explicit_path is not None:
        if not explicit_path.is_file():
            raise FileNotFoundError(f"ملف النموذج غير موجود: {explicit_path}")
        return explicit_path

    candidates = [
        models_dir / "bilstm_model.pt",
        models_dir / "sign_model.pt",
    ]
    config_path = models_dir / "model_config.json"
    if config_path.is_file():
        cfg = json.loads(config_path.read_text(encoding="utf-8"))
        cfg_file = cfg.get("model_file")
        if cfg_file:
            candidates.insert(0, models_dir / cfg_file)

    for candidate in candidates:
        if candidate.is_file():
            return candidate

    raise FileNotFoundError(
        f"لم يتم العثور على bilstm_model.pt أو sign_model.pt داخل {models_dir}."
    )


def load_scaler_params(models_dir: Path, ckpt: dict) -> Tuple[np.ndarray, np.ndarray]:
    if "mean" in ckpt and "std" in ckpt:
        mean = np.asarray(ckpt["mean"], dtype=np.float32)
        scale = np.asarray(ckpt["std"], dtype=np.float32)
    elif (models_dir / "scaler_params.json").is_file():
        params = json.loads((models_dir / "scaler_params.json").read_text(encoding="utf-8"))
        mean = np.asarray(params["mean"], dtype=np.float32)
        scale = np.asarray(params.get("scale", params.get("std")), dtype=np.float32)
    elif (models_dir / "scaler.pkl").is_file():
        scaler = joblib.load(models_dir / "scaler.pkl")
        mean = np.asarray(scaler.mean_, dtype=np.float32)
        scale = np.asarray(scaler.scale_, dtype=np.float32)
    else:
        raise FileNotFoundError(
            "تعذر العثور على معاملات التقييس (mean/std) في نقطة الحفظ أو scaler_params.json أو scaler.pkl."
        )

    safe_scale = np.where(scale < 1e-6, 1.0, scale).astype(np.float32)
    return mean, safe_scale


def load_labels_metadata(labels_path: Path, num_classes: int) -> Tuple[List[str], List[str], dict]:
    if not labels_path.is_file():
        raise FileNotFoundError(f"ملف التصنيفات غير موجود: {labels_path}")

    meta = json.loads(labels_path.read_text(encoding="utf-8"))
    id_to_label: Dict[str, str] = meta["id_to_label"]
    label_to_sign_id: Dict[str, str] = meta.get("label_to_sign_id", {})

    labels = [id_to_label[str(i)] for i in range(num_classes)]
    sign_ids = [label_to_sign_id.get(lbl, "") for lbl in labels]
    return labels, sign_ids, meta


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="تصدير نموذج BiLSTM إلى ONNX وإعدادات Flutter.")
    parser.add_argument("--models-dir", type=Path, default=CURRENT_DIR / "models")
    parser.add_argument("--model-path", type=Path, default=None)
    parser.add_argument("--labels-path", type=Path, default=CURRENT_DIR / "dataset_out" / "labels.json")
    parser.add_argument("--dataset-x", type=Path, default=CURRENT_DIR / "dataset_out" / "X.npy")
    parser.add_argument("--onnx-out", type=Path, default=CURRENT_DIR / "models" / "ma3k_bilstm.onnx")
    parser.add_argument("--meta-out", type=Path, default=CURRENT_DIR / "models" / "model_meta.json")
    parser.add_argument("--sequence-length", type=int, default=48)
    parser.add_argument("--opset-version", type=int, default=14)
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    try:
        model_path = resolve_model_path(args.models_dir, args.model_path)
        ckpt = torch.load(model_path, map_location="cpu", weights_only=False)

        model_type = ckpt.get("model_type", "bilstm")
        if model_type != "bilstm":
            raise ValueError(f"هذا السكريبت مخصص لنموذج BiLSTM، لكن النموذج المحمّل نوعه: {model_type}")

        input_dim = int(ckpt["input_dim"])
        num_classes = int(ckpt["num_classes"])

        base_model = BiLSTMSignClassifier(input_dim=input_dim, num_classes=num_classes)
        base_model.load_state_dict(ckpt["state_dict"])
        base_model.eval()

        mean, scale = load_scaler_params(args.models_dir, ckpt)
        if mean.shape != (input_dim,) or scale.shape != (input_dim,):
            raise ValueError(
                f"عدم تطابق أبعاد التقييس: mean={mean.shape}, scale={scale.shape}, expected=({input_dim},)"
            )

        labels, sign_ids, labels_meta = load_labels_metadata(args.labels_path, num_classes)
        seq_len = int(labels_meta.get("target_frames", args.sequence_length))

        onnx_model = BiLSTMOnnxWrapper(base_model)
        onnx_model.eval()

        dummy_input = torch.randn(1, seq_len, input_dim, dtype=torch.float32)
        args.onnx_out.parent.mkdir(parents=True, exist_ok=True)

        export_kwargs = dict(
            export_params=True,
            opset_version=args.opset_version,
            do_constant_folding=True,
            input_names=["input"],
            output_names=["probs"],
        )
        if "dynamo" in inspect.signature(torch.onnx.export).parameters:
            export_kwargs["dynamo"] = False

        torch.onnx.export(
            onnx_model,
            dummy_input,
            str(args.onnx_out),
            **export_kwargs,
        )
        print(f"تم تصدير نموذج ONNX بنجاح: {args.onnx_out}")

        try:
            import onnx

            checked = onnx.load(str(args.onnx_out))
            onnx.checker.check_model(checked)
            print("تم التحقق من صحة بنية ملف ONNX عبر onnx.checker.")
        except ImportError:
            print("[تنبيه] حزمة onnx غير مثبتة؛ تم تخطي فحص onnx.checker.")

        meta_payload = {
            "sequence_length": seq_len,
            "num_features": input_dim,
            "num_classes": num_classes,
            "labels": labels,
            "sign_ids": sign_ids,
            "scaler_mean": [float(v) for v in mean.tolist()],
            "scaler_scale": [float(v) for v in scale.tolist()],
        }
        args.meta_out.parent.mkdir(parents=True, exist_ok=True)
        args.meta_out.write_text(json.dumps(meta_payload, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"تم حفظ ملف الإعدادات لـ Flutter: {args.meta_out}")

        # التحقق من تطابق مخرجات PyTorch و ONNX Runtime
        if args.dataset_x.is_file():
            X = np.load(args.dataset_x)
            sample_raw = X[0].astype(np.float32)
            sample_norm = standardize_sequences(sample_raw, mean, scale)[np.newaxis, ...]
            sample_source = f"أول عينة من {args.dataset_x.name}"
        else:
            rng = np.random.default_rng(42)
            sample_norm = rng.standard_normal((1, seq_len, input_dim), dtype=np.float32)
            sample_source = "عينة عشوائية"

        with torch.no_grad():
            pt_probs = onnx_model(torch.from_numpy(sample_norm)).numpy()

        try:
            import onnxruntime as ort

            sess = ort.InferenceSession(str(args.onnx_out), providers=["CPUExecutionProvider"])
            ort_probs = sess.run(["probs"], {"input": sample_norm})[0]
            max_abs_diff = float(np.max(np.abs(pt_probs - ort_probs)))
            print(f"[التحقق - {sample_source}] أقصى فرق مطلق (max_abs_diff): {max_abs_diff:.8e}")
            print(
                f"أعلى فئة متوقعة: PyTorch={labels[int(np.argmax(pt_probs[0]))]} | "
                f"ONNX={labels[int(np.argmax(ort_probs[0]))]}"
            )
        except ImportError:
            print(
                "[تنبيه] مكتبة onnxruntime غير مثبتة في بيئة Python الحالية؛ "
                "تعذر حساب max_abs_diff. ثبّتها عبر: pip install onnxruntime"
            )
    except Exception as exc:
        print(f"[خطأ] {exc}", file=sys.stderr)
        raise SystemExit(1) from exc


if __name__ == "__main__":
    main()
