"""
تدريب وتقييم نموذج لغة الإشارة العربية (أوفلاين) وحفظه في ml_pipeline/models/.

يدعم:
- التقييم بتقسيم عشوائي طبقي (--eval-mode random)
- التقييم بتقسيم حسب المؤدي (--eval-mode signer_split) عند توفر signers.npy
- ثلاث معماريات خفيفة وسريعة: bilstm (الافتراضي)، cnn1d، أو sklearn
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import joblib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import torch
import torch.nn as nn
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix
from sklearn.model_selection import GroupShuffleSplit, StratifiedShuffleSplit
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler
from torch.utils.data import DataLoader, TensorDataset

CURRENT_DIR = Path(__file__).resolve().parent
if str(CURRENT_DIR) not in sys.path:
    sys.path.insert(0, str(CURRENT_DIR))

from model_utils import (  # noqa: E402
    BiLSTMSignClassifier,
    CNN1DSignClassifier,
    extract_temporal_stats,
    standardize_sequences,
)


def load_dataset(data_dir: Path) -> Tuple[np.ndarray, np.ndarray, dict, Optional[np.ndarray]]:
    x_path = data_dir / "X.npy"
    y_path = data_dir / "y.npy"
    labels_path = data_dir / "labels.json"
    signers_path = data_dir / "signers.npy"

    for required in (x_path, y_path, labels_path):
        if not required.is_file():
            raise FileNotFoundError(f"الملف المطلوب غير موجود: {required}")

    X = np.load(x_path).astype(np.float32)
    y = np.load(y_path).astype(np.int64)
    labels_meta = json.loads(labels_path.read_text(encoding="utf-8"))
    signers = np.load(signers_path) if signers_path.is_file() else None

    if len(X) != len(y):
        raise ValueError(f"عدم تطابق عدد العينات بين X ({len(X)}) و y ({len(y)})")
    if signers is not None and len(signers) != len(y):
        raise ValueError(f"عدم تطابق عدد العينات بين signers ({len(signers)}) و y ({len(y)})")

    return X, y, labels_meta, signers


def split_indices(
    y: np.ndarray,
    eval_mode: str,
    test_size: float,
    seed: int,
    signers: Optional[np.ndarray] = None,
    test_signers: Optional[List[str]] = None,
) -> Tuple[np.ndarray, np.ndarray]:
    n = len(y)
    if n < 2:
        raise ValueError("يجب توفر عينتين على الأقل لإجراء التدريب والتقييم.")

    if eval_mode == "signer_split":
        if signers is None:
            raise ValueError("لا يمكن استخدام signer_split لأن ملف signers.npy غير موجود.")
        unique_signers = sorted(set(str(s) for s in signers))
        if len(unique_signers) < 2:
            raise ValueError(f"يتطلب signer_split وجود مؤديين اثنين على الأقل، المتاح: {unique_signers}")

        if test_signers:
            test_set = set(test_signers)
            test_mask = np.array([str(s) in test_set for s in signers], dtype=bool)
            train_idx = np.where(~test_mask)[0]
            test_idx = np.where(test_mask)[0]
            if len(train_idx) == 0 or len(test_idx) == 0:
                raise ValueError(f"تحديد --test-signers={test_signers} نتج عنه مجموعة تدريب أو اختبار فارغة.")
            return train_idx, test_idx

        gss = GroupShuffleSplit(n_splits=1, test_size=test_size, random_state=seed)
        return next(gss.split(np.zeros(n), y, groups=signers))

    # eval_mode == "random"
    unique_classes, counts = np.unique(y, return_counts=True)
    if len(unique_classes) > 1 and np.all(counts >= 2):
        sss = StratifiedShuffleSplit(n_splits=1, test_size=test_size, random_state=seed)
        return next(sss.split(np.zeros(n), y))

    rng = np.random.default_rng(seed)
    perm = rng.permutation(n)
    split_at = max(1, int(round(n * (1.0 - test_size))))
    if split_at >= n:
        split_at = n - 1
    return perm[:split_at], perm[split_at:]


def train_torch_model(
    model_type: str,
    X_train: np.ndarray,
    y_train: np.ndarray,
    X_val: np.ndarray,
    y_val: np.ndarray,
    num_classes: int,
    epochs: int,
    batch_size: int,
    lr: float,
    seed: int,
) -> Tuple[nn.Module, np.ndarray, np.ndarray, np.ndarray]:
    torch.manual_seed(seed)
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")

    mean = X_train.mean(axis=(0, 1)).astype(np.float32)
    std = X_train.std(axis=(0, 1)).astype(np.float32)
    std = np.where(std < 1e-6, 1.0, std).astype(np.float32)

    X_train_n = standardize_sequences(X_train, mean, std)
    X_val_n = standardize_sequences(X_val, mean, std)

    input_dim = X_train.shape[2]
    if model_type == "bilstm":
        model: nn.Module = BiLSTMSignClassifier(input_dim=input_dim, num_classes=num_classes)
    elif model_type == "cnn1d":
        model = CNN1DSignClassifier(input_dim=input_dim, num_classes=num_classes)
    else:
        raise ValueError(f"نوع نموذج غير مدعوم: {model_type}")

    model.to(device)
    optimizer = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=1e-4)
    criterion = nn.CrossEntropyLoss()

    train_loader = DataLoader(
        TensorDataset(torch.from_numpy(X_train_n), torch.from_numpy(y_train)),
        batch_size=min(batch_size, len(X_train_n)),
        shuffle=True,
    )

    best_acc = -1.0
    best_state = {k: v.cpu().clone() for k, v in model.state_dict().items()}

    for epoch in range(1, epochs + 1):
        model.train()
        total_loss = 0.0
        for bx, by in train_loader:
            bx, by = bx.to(device), by.to(device)
            optimizer.zero_grad()
            logits = model(bx)
            loss = criterion(logits, by)
            loss.backward()
            optimizer.step()
            total_loss += float(loss.item()) * len(bx)

        model.eval()
        with torch.no_grad():
            val_logits = model(torch.from_numpy(X_val_n).to(device))
            val_preds = val_logits.argmax(dim=1).cpu().numpy()
            val_acc = float(accuracy_score(y_val, val_preds))

        if val_acc >= best_acc:
            best_acc = val_acc
            best_state = {k: v.cpu().clone() for k, v in model.state_dict().items()}

        if epoch == 1 or epoch == epochs or epoch % max(1, epochs // 5) == 0:
            avg_loss = total_loss / max(1, len(X_train_n))
            print(f"Epoch {epoch:02d}/{epochs} | loss={avg_loss:.4f} | val_acc={val_acc:.4f}")

    model.load_state_dict(best_state)
    model.eval()
    with torch.no_grad():
        final_preds = model(torch.from_numpy(X_val_n).to("cpu")).argmax(dim=1).numpy()

    return model.cpu(), final_preds, mean, std


def save_confusion_matrix_plot(cm: np.ndarray, class_names: List[str], out_path: Path) -> None:
    fig, ax = plt.subplots(figsize=(max(6, len(class_names) * 0.6), max(5, len(class_names) * 0.55)))
    im = ax.imshow(cm, interpolation="nearest", cmap=plt.cm.Blues)
    ax.figure.colorbar(im, ax=ax)

    ax.set(
        xticks=np.arange(len(class_names)),
        yticks=np.arange(len(class_names)),
        xticklabels=class_names,
        yticklabels=class_names,
        ylabel="True label",
        xlabel="Predicted label",
        title="Confusion Matrix",
    )
    plt.setp(ax.get_xticklabels(), rotation=45, ha="right", rotation_mode="anchor")

    thresh = cm.max() / 2.0 if cm.size > 0 else 0.0
    for i in range(cm.shape[0]):
        for j in range(cm.shape[1]):
            ax.text(
                j,
                i,
                format(cm[i, j], "d"),
                ha="center",
                va="center",
                color="white" if cm[i, j] > thresh else "black",
            )

    fig.tight_layout()
    fig.savefig(out_path, dpi=150)
    plt.close(fig)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="تدريب وتقييم نموذج لغة الإشارة العربية (أوفلاين).")
    parser.add_argument("--data-dir", type=Path, default=CURRENT_DIR / "dataset_out")
    parser.add_argument("--models-dir", type=Path, default=CURRENT_DIR / "models")
    parser.add_argument(
        "--eval-mode",
        choices=["random", "signer_split"],
        default="random",
        help="طريقة التقسيم: random (عشوائي طبقي) أو signer_split (اختبار على مؤدين جدد).",
    )
    parser.add_argument("--test-signers", nargs="*", default=None, help="أسماء المؤدين للاختبار في وضع signer_split.")
    parser.add_argument("--test-size", type=float, default=0.2)
    parser.add_argument("--model-type", choices=["bilstm", "cnn1d", "sklearn"], default="bilstm")
    parser.add_argument("--epochs", type=int, default=35)
    parser.add_argument("--batch-size", type=int, default=16)
    parser.add_argument("--lr", type=float, default=1e-3)
    parser.add_argument("--seed", type=int, default=42)
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    try:
        X, y, labels_meta, signers = load_dataset(args.data_dir)
        id_to_label: Dict[str, str] = labels_meta["id_to_label"]
        num_classes = int(labels_meta["num_classes"])
        all_label_ids = list(range(num_classes))
        class_names = [id_to_label[str(i)] for i in all_label_ids]

        train_idx, test_idx = split_indices(
            y=y,
            eval_mode=args.eval_mode,
            test_size=args.test_size,
            seed=args.seed,
            signers=signers,
            test_signers=args.test_signers,
        )

        X_train, y_train = X[train_idx], y[train_idx]
        X_test, y_test = X[test_idx], y[test_idx]

        print(f"طريقة التقييم: {args.eval_mode} | نموذج: {args.model_type}")
        print(f"عينات التدريب: {len(X_train)} | عينات الاختبار: {len(X_test)} | الفئات: {num_classes}")

        args.models_dir.mkdir(parents=True, exist_ok=True)
        model_config = {
            "model_type": args.model_type,
            "eval_mode": args.eval_mode,
            "target_frames": int(X.shape[1]),
            "num_features": int(X.shape[2]),
            "num_classes": num_classes,
        }

        if args.model_type == "sklearn":
            X_train_feat = extract_temporal_stats(X_train)
            X_test_feat = extract_temporal_stats(X_test)
            clf = Pipeline([
                ("scaler", StandardScaler()),
                ("rf", RandomForestClassifier(n_estimators=200, random_state=args.seed, n_jobs=-1)),
            ])
            clf.fit(X_train_feat, y_train)
            y_pred = clf.predict(X_test_feat)

            model_path = args.models_dir / "sign_model.joblib"
            joblib.dump(clf, model_path)
            model_config["model_file"] = model_path.name
        else:
            model, y_pred, mean, std = train_torch_model(
                model_type=args.model_type,
                X_train=X_train,
                y_train=y_train,
                X_val=X_test,
                y_val=y_test,
                num_classes=num_classes,
                epochs=args.epochs,
                batch_size=args.batch_size,
                lr=args.lr,
                seed=args.seed,
            )
            model_path = args.models_dir / "sign_model.pt"
            torch.save(
                {
                    "state_dict": model.state_dict(),
                    "model_type": args.model_type,
                    "input_dim": int(X.shape[2]),
                    "num_classes": num_classes,
                    "mean": mean,
                    "std": std,
                },
                model_path,
            )
            model_config["model_file"] = model_path.name

        acc = float(accuracy_score(y_test, y_pred))
        report_text = classification_report(
            y_test,
            y_pred,
            labels=all_label_ids,
            target_names=class_names,
            zero_division=0,
        )
        cm = confusion_matrix(y_test, y_pred, labels=all_label_ids)

        print(f"\n=== نتائج التقييم ===")
        print(f"Accuracy: {acc * 100:.2f}%")
        print("\nClassification Report:")
        print(report_text)

        # حفظ التسميات والإعدادات ومصفوفة الارتباك
        (args.models_dir / "labels.json").write_text(
            json.dumps(labels_meta, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        (args.models_dir / "model_config.json").write_text(
            json.dumps(model_config, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        np.save(args.models_dir / "confusion_matrix.npy", cm)
        save_confusion_matrix_plot(cm, class_names, args.models_dir / "confusion_matrix.png")

        eval_summary = {
            "accuracy": acc,
            "eval_mode": args.eval_mode,
            "model_type": args.model_type,
            "train_samples": int(len(X_train)),
            "test_samples": int(len(X_test)),
        }
        (args.models_dir / "eval_report.json").write_text(
            json.dumps(eval_summary, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )

        print(f"تم حفظ النموذج وملف التسميات ومصفوفة الارتباك في: {args.models_dir}")
    except Exception as exc:
        print(f"[خطأ] {exc}", file=sys.stderr)
        raise SystemExit(1) from exc


if __name__ == "__main__":
    main()
