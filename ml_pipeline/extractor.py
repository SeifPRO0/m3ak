import re
from pathlib import Path
from typing import List

import cv2
import mediapipe as mp
import numpy as np

mp_holistic = mp.solutions.holistic
IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png"}


def _natural_sort_key(path: Path) -> List[object]:
    """مفتاح ترتيب طبيعي لأسماء الملفات (مثل frame_2 قبل frame_10)."""
    return [int(part) if part.isdigit() else part.lower() for part in re.split(r"(\d+)", path.name)]


def _normalize_group(flat_xyz: np.ndarray, anchor_idx: int = 0, scale_mode: str = "hand") -> np.ndarray:
    """
    flat_xyz: مصفوفة مسطحة بطول (N * 3) تمثل إحداثيات (x, y, z)
    anchor_idx: فهرس النقطة المرجعية داخل المجموعة (0 غالباً للأنف أو الرسغ)
    scale_mode: 'hand' لحساب مقياس اليد، 'pose' لحساب مقياس الكتفين، أو 'none'
    """
    pts = flat_xyz.reshape(-1, 3).astype(np.float32)

    # إذا كانت المجموعة كلها أصفار (لم يتم رصدها)، نرجع أصفاراً كما هي
    if np.allclose(pts, 0.0):
        return pts.reshape(-1)

    # 1) الإزاحة النسبية للنقطة المرجعية
    anchor = pts[anchor_idx].copy()
    centered = pts - anchor

    # 2) تطبيع المقياس لتقليل أثر المسافة عن الكاميرا وحجم اليد/الجسم
    scale = 1.0
    if scale_mode == "hand":
        # أقصى مسافة إقليدية بين الرسغ (0) وأي نقطة أخرى في اليد
        dists = np.linalg.norm(centered, axis=1)
        max_dist = float(np.max(dists))
        if max_dist > 1e-6:
            scale = max_dist
    elif scale_mode == "pose" and len(pts) > 12:
        # المسافة بين الكتف الأيسر (11) والكتف الأيمن (12) في MediaPipe Pose
        shoulder_dist = float(np.linalg.norm(pts[11] - pts[12]))
        if shoulder_dist > 1e-6:
            scale = shoulder_dist

    normalized = centered / scale
    return normalized.reshape(-1)


def extract_frame_features(results) -> np.ndarray:
    """
    يستخرج متجه ميزات بطول 225 قيمة لكل إطار:
    - Pose: 33 * 3 = 99
    - Left Hand: 21 * 3 = 63
    - Right Hand: 21 * 3 = 63
    """
    pose_raw = (
        np.array([[lm.x, lm.y, lm.z] for lm in results.pose_landmarks.landmark], dtype=np.float32).flatten()
        if results.pose_landmarks
        else np.zeros(33 * 3, dtype=np.float32)
    )

    lh_raw = (
        np.array([[lm.x, lm.y, lm.z] for lm in results.left_hand_landmarks.landmark], dtype=np.float32).flatten()
        if results.left_hand_landmarks
        else np.zeros(21 * 3, dtype=np.float32)
    )

    rh_raw = (
        np.array([[lm.x, lm.y, lm.z] for lm in results.right_hand_landmarks.landmark], dtype=np.float32).flatten()
        if results.right_hand_landmarks
        else np.zeros(21 * 3, dtype=np.float32)
    )

    # في MediaPipe Pose فهرس الأنف هو 0، وفي Hands فهرس الرسغ هو 0
    pose_norm = _normalize_group(pose_raw, anchor_idx=0, scale_mode="pose")
    lh_norm = _normalize_group(lh_raw, anchor_idx=0, scale_mode="hand")
    rh_norm = _normalize_group(rh_raw, anchor_idx=0, scale_mode="hand")

    return np.concatenate([pose_norm, lh_norm, rh_norm], axis=0)


def resample_sequence(seq: np.ndarray, target_frames: int = 48) -> np.ndarray:
    """
    يضبط تسلسل الإطارات ذي الشكل (T, F) إلى الشكل الثابت (target_frames, F)
    باستخدام استيفاء خطي منتظم عبر الزمن.
    """
    if len(seq) == 0:
        return np.zeros((target_frames, 225), dtype=np.float32)

    if len(seq) == target_frames:
        return seq.astype(np.float32)

    old_indices = np.linspace(0.0, len(seq) - 1, num=len(seq))
    new_indices = np.linspace(0.0, len(seq) - 1, num=target_frames)

    num_features = seq.shape[1]
    resampled = np.empty((target_frames, num_features), dtype=np.float32)

    for f in range(num_features):
        resampled[:, f] = np.interp(new_indices, old_indices, seq[:, f])

    return resampled


def process_video_to_sequence(
    video_path: str,
    target_frames: int = 48,
    min_detection_confidence: float = 0.5,
    min_tracking_confidence: float = 0.5,
) -> np.ndarray:
    """
    يقرأ ملف فيديو ويُرجع مصفوفة بالشكل (target_frames, 225).
    """
    cap = cv2.VideoCapture(video_path)
    frames_features = []

    if not cap.isOpened():
        raise FileNotFoundError(f"تعذر فتح الفيديو: {video_path}")

    with mp_holistic.Holistic(
        min_detection_confidence=min_detection_confidence,
        min_tracking_confidence=min_tracking_confidence,
    ) as holistic:
        while True:
            ret, frame = cap.read()
            if not ret:
                break

            rgb_frame = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
            rgb_frame.flags.writeable = False
            results = holistic.process(rgb_frame)

            feat = extract_frame_features(results)
            frames_features.append(feat)

    cap.release()

    seq = np.array(frames_features, dtype=np.float32)
    return resample_sequence(seq, target_frames=target_frames)


def process_frames_dir_to_sequence(
    frames_dir: str | Path,
    target_frames: int = 48,
    min_detection_confidence: float = 0.5,
    min_tracking_confidence: float = 0.5,
) -> np.ndarray:
    """
    يقرأ مجلد عينة يحتوي على صور إطارات (.jpg/.jpeg/.png) مرتبة تصاعدياً بالاسم،
    ويستخرج 225 ميزة لكل إطار ثم يعيد أخذ العينات زمنياً إلى (target_frames, 225).
    """
    dir_path = Path(frames_dir)
    if not dir_path.is_dir():
        raise FileNotFoundError(f"مجلد الإطارات غير موجود: {dir_path}")

    image_paths = sorted(
        (p for p in dir_path.iterdir() if p.is_file() and p.suffix.lower() in IMAGE_EXTENSIONS),
        key=_natural_sort_key,
    )
    if not image_paths:
        raise ValueError(f"لا توجد صور صالحة (.jpg/.jpeg/.png) داخل: {dir_path}")

    frames_features: List[np.ndarray] = []
    with mp_holistic.Holistic(
        static_image_mode=False,
        min_detection_confidence=min_detection_confidence,
        min_tracking_confidence=min_tracking_confidence,
    ) as holistic:
        for img_path in image_paths:
            frame = cv2.imread(str(img_path))
            if frame is None:
                continue

            rgb_frame = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
            rgb_frame.flags.writeable = False
            results = holistic.process(rgb_frame)
            frames_features.append(extract_frame_features(results))

    if not frames_features:
        raise ValueError(f"تعذر قراءة أي صورة صالحة داخل: {dir_path}")

    seq = np.array(frames_features, dtype=np.float32)
    return resample_sequence(seq, target_frames=target_frames)


if __name__ == "__main__":
    # تجربة سريعة على فيديو
    # arr = process_video_to_sequence("sample.mp4", target_frames=48)
    # print("Output shape:", arr.shape)  # (48, 225)
    print("Extractor module is ready.")