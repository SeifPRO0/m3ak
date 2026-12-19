"""
بناء وتجميع مجموعة بيانات لغة الإشارة العربية (KArSL-502 أو فيديوهات مخصصة).

يكتشف تلقائياً نوع العينات داخل --input-dir:
1) مجلدات عينات صور متسلسلة (.jpg/.jpeg/.png) مثل:
   - <root_dir>/<sign_id>/<sample_folder>/*.jpg
   - <root_dir>/<signer>/<split>/<sign_id>/<sample_folder>/*.jpg
   - <sign_id_dir>/<sample_folder>/*.jpg
2) ملفات فيديو (.mp4/.avi/.mov/.mkv/.webm) مثل:
   - <root_dir>/<class_name>/*.mp4
   - <root_dir>/<signer>/<split>/<class_name>/*.mp4

يحفظ المخرجات في ml_pipeline/dataset_out/ (أو المسار المحدد عبر --output-dir):
- X.npy        : مصفوفة بالشكل (N, 48, 225) نوع float32
- y.npy        : مصفوفة بالشكل (N,) نوع int64
- signers.npy  : معرّف المؤدي لكل عينة (عند توفره)
- labels.json  : خريطة التسميات وأرقام SignID وبيانات العينة الوصفية
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import xml.etree.ElementTree as ET
import zipfile
from collections import Counter
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Sequence, Set, Tuple

import numpy as np

CURRENT_DIR = Path(__file__).resolve().parent
if str(CURRENT_DIR) not in sys.path:
    sys.path.insert(0, str(CURRENT_DIR))

from extractor import (  # noqa: E402
    IMAGE_EXTENSIONS,
    process_frames_dir_to_sequence,
    process_video_to_sequence,
)

try:
    from tqdm import tqdm
except ImportError:  # pragma: no cover - fallback when tqdm is not installed
    def tqdm(iterable: Iterable, total: Optional[int] = None, desc: str = "", **_: object) -> Iterable:
        items = list(iterable)
        n = total if total is not None else len(items)
        for idx, item in enumerate(items, start=1):
            if idx == 1 or idx == n or idx % max(1, n // 10) == 0:
                print(f"{desc}: {idx}/{n}")
            yield item


DEFAULT_VIDEO_EXTENSIONS = (".mp4", ".avi", ".mov", ".mkv", ".webm")


@dataclass(frozen=True)
class DatasetSample:
    path: Path
    kind: str  # "frames_dir" | "video"
    sign_id: str
    signer: Optional[str] = None
    split: Optional[str] = None


def _normalize_sign_id(raw_id: str) -> str:
    """يوحّد صيغة كود الإشارة للمقارنة (مثلاً '0134' و '134' -> '134')."""
    cleaned = str(raw_id).strip()
    if cleaned.isdigit():
        return str(int(cleaned))
    return cleaned


def _extract_signer_from_name(name: str) -> Optional[str]:
    """يستخرج معرّف المؤدي من البادئة الأولى للاسم (مثل '03' من '03_01_0134_...')."""
    head = name.split("_", 1)[0].strip()
    if head.isdigit() and 1 <= len(head) <= 4:
        return head
    return None


def load_allowed_ids(allowed_arg: Optional[str]) -> Optional[Set[str]]:
    """يقرأ --allowed-ids كقائمة مفصولة بفواصل أو كملف نصي/JSON."""
    if not allowed_arg:
        return None

    candidate_path = Path(allowed_arg)
    raw_tokens: List[str] = []

    if candidate_path.is_file():
        content = candidate_path.read_text(encoding="utf-8").strip()
        if candidate_path.suffix.lower() == ".json":
            data = json.loads(content)
            if isinstance(data, list):
                raw_tokens = [str(x) for x in data]
            elif isinstance(data, dict):
                raw_tokens = [str(k) for k in data.keys()]
            else:
                raise ValueError(f"صيغة JSON غير مدعومة في ملف {candidate_path}")
        else:
            raw_tokens = [tok for tok in re.split(r"[\s,;]+", content) if tok]
    else:
        raw_tokens = [tok for tok in re.split(r"[\s,;]+", allowed_arg.strip()) if tok]

    if not raw_tokens:
        raise ValueError("قائمة --allowed-ids فارغة.")

    return {_normalize_sign_id(tok) for tok in raw_tokens}


def load_labels_from_excel(excel_path: Path) -> Dict[str, str]:
    """
    يقرأ ملف KARSL-502_Labels.xlsx ويربط SignID الموحّد بالاسم العربي (Sign-Arabic).
    يعمل بدون اعتماديات خارجية عبر zipfile + ElementTree (مع دعم openpyxl إن وجد).
    """
    if not excel_path.is_file():
        raise FileNotFoundError(f"ملف التسميات غير موجود: {excel_path}")

    rows: List[List[str]] = []
    try:
        with zipfile.ZipFile(excel_path, "r") as zf:
            shared_strings: List[str] = []
            if "xl/sharedStrings.xml" in zf.namelist():
                ss_root = ET.fromstring(zf.read("xl/sharedStrings.xml"))
                ns = {"a": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
                for si in ss_root.findall("a:si", ns):
                    shared_strings.append("".join(t.text or "" for t in si.findall(".//a:t", ns)))

            sheet_name = "xl/worksheets/sheet1.xml"
            if sheet_name not in zf.namelist():
                sheets = sorted(n for n in zf.namelist() if n.startswith("xl/worksheets/sheet") and n.endswith(".xml"))
                if not sheets:
                    raise ValueError(f"لا توجد أوراق عمل داخل {excel_path}")
                sheet_name = sheets[0]

            sheet_root = ET.fromstring(zf.read(sheet_name))
            ns = {"a": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
            for row_el in sheet_root.findall(".//a:row", ns):
                vals: List[str] = []
                for cell in row_el.findall("a:c", ns):
                    cell_type = cell.attrib.get("t")
                    v_el = cell.find("a:v", ns)
                    if v_el is not None and v_el.text is not None:
                        if cell_type == "s":
                            vals.append(shared_strings[int(v_el.text)])
                        else:
                            vals.append(v_el.text)
                    else:
                        is_el = cell.find("a:is", ns)
                        if is_el is not None:
                            vals.append("".join(t.text or "" for t in is_el.findall(".//a:t", ns)))
                        else:
                            vals.append("")
                if any(v.strip() for v in vals):
                    rows.append(vals)
    except zipfile.BadZipFile as exc:
        raise ValueError(f"الملف ليس بصيغة xlsx صالحة: {excel_path}") from exc

    if len(rows) < 2:
        raise ValueError(f"ملف التسميات فارغ أو لا يحتوي على صفوف بيانات: {excel_path}")

    header = [h.strip().lower() for h in rows[0]]
    id_col = next((i for i, h in enumerate(header) if "signid" in h or h == "id"), 0)
    ar_col = next((i for i, h in enumerate(header) if "arabic" in h), 1 if len(header) > 1 else 0)

    mapping: Dict[str, str] = {}
    for row in rows[1:]:
        if len(row) <= max(id_col, ar_col):
            continue
        raw_id = row[id_col].strip()
        arabic_name = row[ar_col].strip()
        if not raw_id:
            continue
        # إزالة ".0" إذا خزّن Excel الرقم كعشري
        if raw_id.endswith(".0") and raw_id[:-2].isdigit():
            raw_id = raw_id[:-2]
        mapping[_normalize_sign_id(raw_id)] = arabic_name or raw_id

    return mapping


def discover_samples(
    input_dir: Path,
    video_extensions: Sequence[str] = DEFAULT_VIDEO_EXTENSIONS,
    allowed_ids: Optional[Set[str]] = None,
) -> List[DatasetSample]:
    """يكتشف مجلدات صور الإطارات المتسلسلة وملفات الفيديو تلقائياً."""
    if not input_dir.is_dir():
        raise FileNotFoundError(f"مجلد الإدخال غير موجود: {input_dir}")

    vid_ext_set = {e.lower() if e.startswith(".") else f".{e.lower()}" for e in video_extensions}
    samples: List[DatasetSample] = []

    for root_str, dir_names, file_names in os.walk(input_dir):
        dir_names.sort()
        file_names.sort()
        current_dir = Path(root_str)

        image_files = [f for f in file_names if Path(f).suffix.lower() in IMAGE_EXTENSIONS]
        video_files = [f for f in file_names if Path(f).suffix.lower() in vid_ext_set]

        if image_files:
            rel_parts = current_dir.relative_to(input_dir).parts if current_dir != input_dir else ()
            sample_name = current_dir.name
            signer_from_name = _extract_signer_from_name(sample_name)

            if len(rel_parts) == 0:
                # تمرير مجلد العينة مباشرة
                sign_id = current_dir.parent.name
                signer = signer_from_name
                split = None
            elif len(rel_parts) == 1:
                # تمرير مجلد SignID مباشرة: <sign_id_dir>/<sample_folder>/*.jpg
                sign_id = input_dir.name
                signer = signer_from_name
                split = None
            elif len(rel_parts) == 2:
                # <root>/<sign_id>/<sample_folder>/*.jpg
                sign_id = rel_parts[0]
                signer = signer_from_name
                split = None
            elif len(rel_parts) == 3:
                # <root>/<signer>/<sign_id>/<sample_folder>/*.jpg
                signer = rel_parts[0] or signer_from_name
                sign_id = rel_parts[1]
                split = None
            else:
                # <root>/<signer>/<split>/<sign_id>/<sample_folder>/*.jpg
                signer = rel_parts[0] or signer_from_name
                split = rel_parts[1]
                sign_id = rel_parts[-2]

            if allowed_ids is None or _normalize_sign_id(sign_id) in allowed_ids:
                samples.append(
                    DatasetSample(
                        path=current_dir,
                        kind="frames_dir",
                        sign_id=sign_id,
                        signer=signer,
                        split=split,
                    )
                )
            # لا داعي للنزول داخل مجلد الإطارات نفسه
            dir_names[:] = []
            continue

        for fname in video_files:
            fpath = current_dir / fname
            rel_parts = fpath.relative_to(input_dir).parts
            signer_from_name = _extract_signer_from_name(fpath.stem)

            if len(rel_parts) == 2:
                sign_id = rel_parts[0]
                signer = signer_from_name
                split = None
            elif len(rel_parts) == 3:
                signer = rel_parts[0] or signer_from_name
                sign_id = rel_parts[1]
                split = None
            elif len(rel_parts) >= 4:
                signer = rel_parts[0] or signer_from_name
                split = rel_parts[1]
                sign_id = rel_parts[-2]
            else:
                continue

            if allowed_ids is None or _normalize_sign_id(sign_id) in allowed_ids:
                samples.append(
                    DatasetSample(
                        path=fpath,
                        kind="video",
                        sign_id=sign_id,
                        signer=signer,
                        split=split,
                    )
                )

    return samples


def build_dataset(
    input_dir: Path,
    output_dir: Path,
    target_frames: int = 48,
    min_detection_confidence: float = 0.5,
    min_tracking_confidence: float = 0.5,
    extensions: Sequence[str] = DEFAULT_VIDEO_EXTENSIONS,
    labels_excel: Optional[Path] = None,
    allowed_ids_arg: Optional[str] = None,
    max_samples: Optional[int] = None,
) -> Tuple[Path, dict]:
    allowed_ids = load_allowed_ids(allowed_ids_arg)
    excel_labels = load_labels_from_excel(labels_excel) if labels_excel else {}

    samples = discover_samples(input_dir, video_extensions=extensions, allowed_ids=allowed_ids)
    if not samples:
        raise ValueError(
            f"لم يتم العثور على أي عينات صالحة داخل {input_dir}. "
            "تأكد من وجود مجلدات صور (<sign_id>/<sample_folder>/*.jpg) أو ملفات فيديو."
        )

    if max_samples is not None and max_samples > 0:
        samples = samples[:max_samples]

    def resolve_label(sign_id: str) -> str:
        norm = _normalize_sign_id(sign_id)
        if norm in excel_labels:
            return excel_labels[norm]
        return sign_id

    unique_sign_ids = sorted({s.sign_id for s in samples})
    sign_id_to_label = {sid: resolve_label(sid) for sid in unique_sign_ids}

    # ضمان عدم تضارب التسميات عند تكرار نفس الاسم العربي لأكثر من SignID
    label_counts_check = Counter(sign_id_to_label.values())
    final_sign_id_to_label: Dict[str, str] = {}
    for sid, lbl in sign_id_to_label.items():
        if label_counts_check[lbl] > 1 and lbl != sid:
            final_sign_id_to_label[sid] = f"{lbl} ({sid})"
        else:
            final_sign_id_to_label[sid] = lbl

    unique_labels = sorted(set(final_sign_id_to_label.values()))
    label_to_id = {label: idx for idx, label in enumerate(unique_labels)}
    id_to_label = {str(idx): label for label, idx in label_to_id.items()}
    label_to_sign_id = {lbl: sid for sid, lbl in final_sign_id_to_label.items()}

    features_list: List[np.ndarray] = []
    labels_list: List[int] = []
    signers_list: List[str] = []
    skipped_samples: List[dict] = []

    has_any_signer = any(s.signer is not None for s in samples)

    for sample in tqdm(samples, total=len(samples), desc="استخراج الميزات"):
        try:
            if sample.kind == "frames_dir":
                seq = process_frames_dir_to_sequence(
                    frames_dir=sample.path,
                    target_frames=target_frames,
                    min_detection_confidence=min_detection_confidence,
                    min_tracking_confidence=min_tracking_confidence,
                )
            else:
                seq = process_video_to_sequence(
                    video_path=str(sample.path),
                    target_frames=target_frames,
                    min_detection_confidence=min_detection_confidence,
                    min_tracking_confidence=min_tracking_confidence,
                )

            if seq.shape != (target_frames, 225):
                raise ValueError(f"شكل غير متوقع للمخرجات: {seq.shape}")
            if np.isnan(seq).any() or np.isinf(seq).any():
                raise ValueError("تحتوي المصفوفة على قيم NaN أو Inf")

            resolved_label = final_sign_id_to_label[sample.sign_id]
            features_list.append(seq.astype(np.float32))
            labels_list.append(label_to_id[resolved_label])
            if has_any_signer:
                signers_list.append(sample.signer or "unknown")
        except Exception as exc:
            skipped_samples.append({"path": str(sample.path), "error": str(exc)})

    if not features_list:
        raise RuntimeError(
            f"فشلت معالجة جميع العينات ({len(skipped_samples)} عينة). "
            f"أول خطأ: {skipped_samples[0] if skipped_samples else 'غير معروف'}"
        )

    X = np.stack(features_list, axis=0).astype(np.float32)
    y = np.array(labels_list, dtype=np.int64)

    output_dir.mkdir(parents=True, exist_ok=True)
    np.save(output_dir / "X.npy", X)
    np.save(output_dir / "y.npy", y)

    if has_any_signer:
        signers_arr = np.array(signers_list)
        np.save(output_dir / "signers.npy", signers_arr)

    class_counts = Counter(id_to_label[str(idx)] for idx in labels_list)
    sample_kinds = Counter(s.kind for s in samples)
    metadata = {
        "label_to_id": label_to_id,
        "id_to_label": id_to_label,
        "sign_id_to_label": final_sign_id_to_label,
        "label_to_sign_id": label_to_sign_id,
        "num_samples": int(X.shape[0]),
        "num_classes": len(unique_labels),
        "target_frames": int(target_frames),
        "num_features": int(X.shape[2]),
        "has_signers": bool(has_any_signer),
        "unique_signers": sorted(set(signers_list)) if has_any_signer else [],
        "sample_kinds": dict(sample_kinds),
        "class_counts": dict(sorted(class_counts.items())),
        "skipped_count": len(skipped_samples),
        "skipped_samples": skipped_samples[:50],
    }

    labels_path = output_dir / "labels.json"
    labels_path.write_text(json.dumps(metadata, ensure_ascii=False, indent=2), encoding="utf-8")

    return output_dir, metadata


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="بناء مجموعة بيانات (X.npy, y.npy, signers.npy, labels.json) من صور الإطارات أو الفيديوهات."
    )
    parser.add_argument(
        "--input-dir",
        type=Path,
        required=True,
        help="المجلد الرئيسي للعينات (<sign_id>/<sample_folder>/*.jpg أو فيديوهات).",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=CURRENT_DIR / "dataset_out",
        help="مجلد حفظ المخرجات (الافتراضي: ml_pipeline/dataset_out).",
    )
    parser.add_argument(
        "--labels-excel",
        type=Path,
        default=None,
        help="مسار ملف KARSL-502_Labels.xlsx لربط SignID بالاسم العربي.",
    )
    parser.add_argument(
        "--allowed-ids",
        type=str,
        default=None,
        help="أكواد SignID المسموحة مفصولة بفواصل (مثل 0080,0134) أو مسار ملف نصي/JSON.",
    )
    parser.add_argument("--target-frames", type=int, default=48, help="عدد الإطارات الموحد لكل عينة (48).")
    parser.add_argument("--min-detection-confidence", type=float, default=0.5)
    parser.add_argument("--min-tracking-confidence", type=float, default=0.5)
    parser.add_argument("--extensions", nargs="+", default=list(DEFAULT_VIDEO_EXTENSIONS))
    parser.add_argument("--max-samples", "--max-videos", dest="max_samples", type=int, default=None)
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    try:
        out_dir, meta = build_dataset(
            input_dir=args.input_dir,
            output_dir=args.output_dir,
            target_frames=args.target_frames,
            min_detection_confidence=args.min_detection_confidence,
            min_tracking_confidence=args.min_tracking_confidence,
            extensions=args.extensions,
            labels_excel=args.labels_excel,
            allowed_ids_arg=args.allowed_ids,
            max_samples=args.max_samples,
        )
        print("\n=== تم بناء مجموعة البيانات بنجاح ===")
        print(f"المسار: {out_dir}")
        print(f"نوع العينات: {meta['sample_kinds']}")
        print(f"عدد العينات: {meta['num_samples']} | عدد الفئات: {meta['num_classes']}")
        print(f"الأبعاد: ({meta['num_samples']}, {meta['target_frames']}, {meta['num_features']})")
        print(f"المؤدون (signers.npy): {meta['unique_signers'] if meta['has_signers'] else 'غير متوفر'}")
        if meta["skipped_count"] > 0:
            print(f"تنبيه: تم تخطي {meta['skipped_count']} عينة بسبب أخطاء في القراءة.")
    except Exception as exc:
        print(f"[خطأ] {exc}", file=sys.stderr)
        raise SystemExit(1) from exc


if __name__ == "__main__":
    main()
