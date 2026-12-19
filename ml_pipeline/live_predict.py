"""
اختبار حي بالكاميرا للترجمة الفورية للغة الإشارة العربية (أوفلاين بالكامل).

يفتح كاميرا الويب عبر OpenCV، يجمع نافذة منزلقة (Sliding Window) من آخر 48 إطاراً
باستخدام extract_frame_features من extractor.py، ويشغّل النموذج المحفوظ في ml_pipeline/models/.
"""

from __future__ import annotations

import argparse
import json
import sys
from collections import deque
from pathlib import Path
from typing import Deque, Dict, Tuple

import cv2
import joblib
import mediapipe as mp
import numpy as np
import torch

CURRENT_DIR = Path(__file__).resolve().parent
if str(CURRENT_DIR) not in sys.path:
    sys.path.insert(0, str(CURRENT_DIR))

from extractor import extract_frame_features, mp_holistic  # noqa: E402
from model_utils import (  # noqa: E402
    BiLSTMSignClassifier,
    CNN1DSignClassifier,
    extract_temporal_stats,
    standardize_sequences,
)

mp_drawing = mp.solutions.drawing_utils


def load_saved_model(models_dir: Path) -> Tuple[dict, Dict[str, str], object]:
    config_path = models_dir / "model_config.json"
    labels_path = models_dir / "labels.json"
    if not config_path.is_file() or not labels_path.is_file():
        raise FileNotFoundError(
            f"لم يتم العثور على ملفات النموذج في {models_dir}. شغّل train_model.py أولاً."
        )

    config = json.loads(config_path.read_text(encoding="utf-8"))
    labels_meta = json.loads(labels_path.read_text(encoding="utf-8"))
    id_to_label: Dict[str, str] = labels_meta["id_to_label"]

    model_file = models_dir / config["model_file"]
    if not model_file.is_file():
        raise FileNotFoundError(f"ملف الأوزان غير موجود: {model_file}")

    model_type = config["model_type"]
    if model_type == "sklearn":
        predictor = joblib.load(model_file)
        return config, id_to_label, predictor

    ckpt = torch.load(model_file, map_location="cpu", weights_only=False)
    input_dim = int(ckpt["input_dim"])
    num_classes = int(ckpt["num_classes"])

    if model_type == "bilstm":
        model: torch.nn.Module = BiLSTMSignClassifier(input_dim=input_dim, num_classes=num_classes)
    elif model_type == "cnn1d":
        model = CNN1DSignClassifier(input_dim=input_dim, num_classes=num_classes)
    else:
        raise ValueError(f"نوع نموذج غير مدعوم: {model_type}")

    model.load_state_dict(ckpt["state_dict"])
    model.eval()
    predictor = {
        "model": model,
        "mean": np.asarray(ckpt["mean"], dtype=np.float32),
        "std": np.asarray(ckpt["std"], dtype=np.float32),
    }
    return config, id_to_label, predictor


def predict_window(
    window: np.ndarray,
    config: dict,
    id_to_label: Dict[str, str],
    predictor: object,
) -> Tuple[str, float]:
    model_type = config["model_type"]
    if model_type == "sklearn":
        feat = extract_temporal_stats(window)
        probs = predictor.predict_proba(feat)[0]  # type: ignore[attr-defined]
        best_idx = int(np.argmax(probs))
        return id_to_label[str(best_idx)], float(probs[best_idx])

    bundle = predictor  # type: ignore[assignment]
    seq_norm = standardize_sequences(window, bundle["mean"], bundle["std"])
    tensor = torch.from_numpy(seq_norm).unsqueeze(0)  # (1, T, F)
    with torch.no_grad():
        logits = bundle["model"](tensor)
        probs = torch.softmax(logits, dim=1)[0].numpy()
    best_idx = int(np.argmax(probs))
    return id_to_label[str(best_idx)], float(probs[best_idx])


def draw_overlay_text(frame: np.ndarray, text: str, confidence: float, threshold: float) -> np.ndarray:
    """يرسم النص العربي والإنجليزي بوضوح على إطار OpenCV باستخدام Pillow عند توفره."""
    h, w = frame.shape[:2]
    cv2.rectangle(frame, (0, 0), (w, 64), (20, 30, 45), -1)

    display_text = f"{text} ({confidence * 100:.1f}%)" if confidence >= threshold else f"... ({confidence * 100:.1f}%)"
    color = (0, 230, 140) if confidence >= threshold else (180, 180, 180)

    try:
        import arabic_reshaper
        from bidi.algorithm import get_display
        from PIL import Image, ImageDraw, ImageFont

        reshaped = arabic_reshaper.reshape(display_text)
        bidi_text = get_display(reshaped)

        pil_img = Image.fromarray(cv2.cvtColor(frame, cv2.COLOR_BGR2RGB))
        draw = ImageDraw.Draw(pil_img)

        font = None
        for font_path in (
            r"C:\Windows\Fonts\arial.ttf",
            r"C:\Windows\Fonts\tahoma.ttf",
            r"C:\Windows\Fonts\segoeui.ttf",
        ):
            if Path(font_path).is_file():
                font = ImageFont.truetype(font_path, 28)
                break
        if font is None:
            font = ImageFont.load_default()

        rgb_color = (color[2], color[1], color[0])
        draw.text((16, 16), bidi_text, font=font, fill=rgb_color)
        return cv2.cvtColor(np.array(pil_img), cv2.COLOR_RGB2BGR)
    except Exception:
        cv2.putText(frame, display_text, (16, 42), cv2.FONT_HERSHEY_SIMPLEX, 1.0, color, 2)
        return frame


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="الاختبار الحي بالكاميرا لنموذج لغة الإشارة العربية.")
    parser.add_argument("--models-dir", type=Path, default=CURRENT_DIR / "models")
    parser.add_argument("--camera-id", type=int, default=0)
    parser.add_argument("--confidence-threshold", type=float, default=0.55)
    parser.add_argument("--stride", type=int, default=3, help="تشغيل التنبؤ كل N إطار لتقليل الحمل.")
    parser.add_argument("--no-landmarks", action="store_true", help="إخفاء رسم نقاط اليدين والجسم والوجه.")
    parser.add_argument("--draw-face", action="store_true", help="إظهار رسم نقاط الوجه (FACEMESH_CONTOURS).")
    parser.add_argument("--draw-pose", action="store_true", help="إظهار رسم نقاط الجسم (POSE_CONNECTIONS).")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    try:
        config, id_to_label, predictor = load_saved_model(args.models_dir)
        target_frames = int(config.get("target_frames", 48))

        cap = cv2.VideoCapture(args.camera_id)
        if not cap.isOpened():
            raise RuntimeError(f"تعذر فتح الكاميرا رقم {args.camera_id}. تأكد من توصيل الكاميرا.")

        window: Deque[np.ndarray] = deque(maxlen=target_frames)
        frame_count = 0
        current_label = "جاري تجميع الإطارات..."
        current_conf = 0.0
        draw_face = bool(args.draw_face)
        draw_pose = bool(args.draw_pose)
        face_spec = mp_drawing.DrawingSpec(color=(80, 220, 120), thickness=1, circle_radius=1)

        print(
            "الكاميرا تعمل الآن. اضغط 'f' لتبديل نقاط الوجه، 'p' لتبديل نقاط الجسم، "
            "و'q' أو 'ESC' للخروج."
        )
        print(
            f"[الحالة الأولية] نقاط الوجه: {'مفعّلة' if draw_face else 'مخفية'} | "
            f"نقاط الجسم: {'مفعّلة' if draw_pose else 'مخفية'}"
        )
        with mp_holistic.Holistic(min_detection_confidence=0.5, min_tracking_confidence=0.5) as holistic:
            while True:
                ret, frame = cap.read()
                if not ret:
                    break

                frame = cv2.flip(frame, 1)
                rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
                rgb.flags.writeable = False
                results = holistic.process(rgb)

                if not args.no_landmarks:
                    if draw_pose:
                        mp_drawing.draw_landmarks(
                            frame,
                            results.pose_landmarks,
                            mp_holistic.POSE_CONNECTIONS,
                        )
                    if draw_face:
                        mp_drawing.draw_landmarks(
                            frame,
                            results.face_landmarks,
                            mp_holistic.FACEMESH_CONTOURS,
                            landmark_drawing_spec=face_spec,
                            connection_drawing_spec=face_spec,
                        )
                    mp_drawing.draw_landmarks(frame, results.left_hand_landmarks, mp_holistic.HAND_CONNECTIONS)
                    mp_drawing.draw_landmarks(frame, results.right_hand_landmarks, mp_holistic.HAND_CONNECTIONS)

                feat = extract_frame_features(results)
                window.append(feat)
                frame_count += 1

                if len(window) == target_frames and frame_count % max(1, args.stride) == 0:
                    seq = np.stack(list(window), axis=0).astype(np.float32)
                    current_label, current_conf = predict_window(seq, config, id_to_label, predictor)
                elif len(window) < target_frames:
                    current_label = f"Warmup {len(window)}/{target_frames}"
                    current_conf = 0.0

                frame = draw_overlay_text(frame, current_label, current_conf, args.confidence_threshold)
                status_text = (
                    f"Face[f]: {'ON' if draw_face else 'OFF'} | "
                    f"Pose[p]: {'ON' if draw_pose else 'OFF'} | "
                    "Quit[q/ESC]"
                )
                cv2.putText(
                    frame,
                    status_text,
                    (12, frame.shape[0] - 14),
                    cv2.FONT_HERSHEY_SIMPLEX,
                    0.55,
                    (220, 220, 220),
                    1,
                    cv2.LINE_AA,
                )
                cv2.imshow("m3ak - Live Arabic Sign Language", frame)

                key = cv2.waitKey(1) & 0xFF
                if key in (ord("q"), 27):
                    break
                if key in (ord("f"), ord("F")):
                    draw_face = not draw_face
                    print(f"[تبديل] نقاط الوجه: {'مفعّلة' if draw_face else 'مخفية'}")
                elif key in (ord("p"), ord("P")):
                    draw_pose = not draw_pose
                    print(f"[تبديل] نقاط الجسم: {'مفعّلة' if draw_pose else 'مخفية'}")

        cap.release()
        cv2.destroyAllWindows()
    except Exception as exc:
        print(f"[خطأ] {exc}", file=sys.stderr)
        raise SystemExit(1) from exc


if __name__ == "__main__":
    main()
