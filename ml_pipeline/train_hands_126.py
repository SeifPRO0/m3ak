import json
from pathlib import Path

import numpy as np
import onnx
import onnxruntime as ort
import torch
import torch.nn as nn
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler
from torch.utils.data import DataLoader, Dataset

DATASET_DIR = Path(r"C:\Users\PRO\Downloads\KArSL-502-20261214T190705Z-1-003\dataset_out")
PROJECT_ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = PROJECT_ROOT / "assets" / "ml"
ONNX_PATH = OUT_DIR / "dynamic_model.onnx"
META_PATH = OUT_DIR / "model_meta.json"

SEED = 42
BATCH_SIZE = 32
EPOCHS = 45
LR = 1.5e-3
WEIGHT_DECAY = 1e-4


def set_seed(seed: int) -> None:
    np.random.seed(seed)
    torch.manual_seed(seed)


class HandSequenceDataset(Dataset):
    def __init__(self, x: np.ndarray, y: np.ndarray, augment: bool = False):
        self.x = x.astype(np.float32)
        self.y = y.astype(np.int64)
        self.augment = augment

    def __len__(self) -> int:
        return len(self.x)

    def __getitem__(self, idx: int):
        seq = self.x[idx].copy()
        if self.augment:
            # Slight Gaussian jitter to simulate mobile camera landmark noise
            seq += np.random.normal(0.0, 0.03, size=seq.shape).astype(np.float32)
            # Random small amplitude scaling
            scale = np.random.uniform(0.92, 1.08)
            seq *= np.float32(scale)
            # Random tiny frame dropout (zero out 0..2 frames)
            if np.random.rand() < 0.3:
                drop_idx = np.random.randint(0, len(seq))
                seq[drop_idx] = 0.0
        return torch.from_numpy(seq), torch.tensor(self.y[idx], dtype=torch.long)


class HandDynamicBiLSTM(nn.Module):
    def __init__(self, num_features: int, num_classes: int, hidden_size: int = 96):
        super().__init__()
        self.proj = nn.Sequential(
            nn.Linear(num_features, 128),
            nn.LayerNorm(128),
            nn.GELU(),
            nn.Dropout(0.2),
        )
        self.lstm = nn.LSTM(
            input_size=128,
            hidden_size=hidden_size,
            num_layers=2,
            batch_first=True,
            bidirectional=True,
            dropout=0.25,
        )
        self.head = nn.Sequential(
            nn.LayerNorm(hidden_size * 2),
            nn.Dropout(0.3),
            nn.Linear(hidden_size * 2, num_classes),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        h = self.proj(x)
        out, _ = self.lstm(h)
        # Global mean pooling over time for robustness to gesture speed/offset
        pooled = out.mean(dim=1)
        return self.head(pooled)


class SoftmaxWrapper(nn.Module):
    def __init__(self, core: nn.Module):
        super().__init__()
        self.core = core

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return torch.softmax(self.core(x), dim=-1)


def main() -> None:
    set_seed(SEED)
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    print(f"Loading dataset from: {DATASET_DIR}")
    x_full = np.load(DATASET_DIR / "X.npy")  # (N, 48, 225)
    y = np.load(DATASET_DIR / "y.npy")       # (N,)
    with open(DATASET_DIR / "labels.json", "r", encoding="utf-8") as f:
        labels_info = json.load(f)

    # Extract hand-only features: [leftHand(63), rightHand(63)] = 126
    x_hands = x_full[:, :, 99:225].astype(np.float32)
    n_samples, seq_len, num_features = x_hands.shape
    num_classes = int(labels_info["num_classes"])

    id_to_label = labels_info["id_to_label"]
    label_to_sign_id = labels_info.get("label_to_sign_id", {})
    labels = [id_to_label[str(i)] for i in range(num_classes)]
    sign_ids = [label_to_sign_id.get(lbl, "") for lbl in labels]

    print(f"Samples: {n_samples}, SeqLen: {seq_len}, Features: {num_features}, Classes: {num_classes}")

    x_train, x_val, y_train, y_val = train_test_split(
        x_hands, y, test_size=0.2, random_state=SEED, stratify=y
    )

    # Fit StandardScaler ONLY on training frames
    scaler = StandardScaler()
    x_train_2d = x_train.reshape(-1, num_features)
    scaler.fit(x_train_2d)

    scaler_mean = scaler.mean_.astype(np.float32)
    scaler_scale = scaler.scale_.astype(np.float32)
    scaler_scale = np.where(np.abs(scaler_scale) < 1e-6, 1.0, scaler_scale).astype(np.float32)

    x_train_norm = ((x_train - scaler_mean) / scaler_scale).astype(np.float32)
    x_val_norm = ((x_val - scaler_mean) / scaler_scale).astype(np.float32)

    train_loader = DataLoader(
        HandSequenceDataset(x_train_norm, y_train, augment=True),
        batch_size=BATCH_SIZE,
        shuffle=True,
    )
    val_loader = DataLoader(
        HandSequenceDataset(x_val_norm, y_val, augment=False),
        batch_size=BATCH_SIZE,
        shuffle=False,
    )

    model = HandDynamicBiLSTM(num_features=num_features, num_classes=num_classes)
    criterion = nn.CrossEntropyLoss(label_smoothing=0.05)
    optimizer = torch.optim.AdamW(model.parameters(), lr=LR, weight_decay=WEIGHT_DECAY)
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=EPOCHS)

    best_val_acc = 0.0
    best_state = None

    for epoch in range(1, EPOCHS + 1):
        model.train()
        train_loss = 0.0
        for bx, by in train_loader:
            optimizer.zero_grad()
            logits = model(bx)
            loss = criterion(logits, by)
            loss.backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
            optimizer.step()
            train_loss += loss.item() * len(by)
        scheduler.step()

        model.eval()
        correct = 0
        total = 0
        with torch.no_grad():
            for bx, by in val_loader:
                preds = model(bx).argmax(dim=-1)
                correct += (preds == by).sum().item()
                total += len(by)
        val_acc = correct / max(1, total)

        if val_acc >= best_val_acc:
            best_val_acc = val_acc
            best_state = {k: v.detach().cpu().clone() for k, v in model.state_dict().items()}

        if epoch == 1 or epoch % 5 == 0 or epoch == EPOCHS:
            print(
                f"Epoch {epoch:02d}/{EPOCHS} | "
                f"Train Loss: {train_loss / len(x_train):.4f} | "
                f"Val Acc: {val_acc * 100:.2f}% (Best: {best_val_acc * 100:.2f}%)"
            )

    assert best_state is not None
    model.load_state_dict(best_state)
    model.eval()

    wrapped = SoftmaxWrapper(model)
    wrapped.eval()

    dummy_input = torch.zeros(1, seq_len, num_features, dtype=torch.float32)
    print(f"Exporting ONNX model to: {ONNX_PATH}")
    torch.onnx.export(
        wrapped,
        dummy_input,
        str(ONNX_PATH),
        export_params=True,
        opset_version=14,
        do_constant_folding=True,
        input_names=["input"],
        output_names=["probabilities"],
        dynamic_axes={
            "input": {0: "batch_size"},
            "probabilities": {0: "batch_size"},
        },
        dynamo=False,
    )

    # Validate ONNX graph
    onnx_model = onnx.load(str(ONNX_PATH))
    onnx.checker.check_model(onnx_model)

    # Verify ONNXRuntime inference matches PyTorch
    sess = ort.InferenceSession(str(ONNX_PATH), providers=["CPUExecutionProvider"])
    input_name = sess.get_inputs()[0].name
    ort_probs = sess.run(None, {input_name: x_val_norm})[0]
    with torch.no_grad():
        pt_probs = wrapped(torch.from_numpy(x_val_norm)).numpy()

    max_diff = float(np.max(np.abs(ort_probs - pt_probs)))
    ort_acc = float((ort_probs.argmax(axis=-1) == y_val).mean())
    print(f"ONNX Verification | Max Diff: {max_diff:.6f} | Val Acc (ORT): {ort_acc * 100:.2f}%")
    print(f"ONNX Size: {ONNX_PATH.stat().st_size / 1024:.1f} KB")

    meta = {
        "sequence_length": seq_len,
        "num_features": num_features,
        "num_classes": num_classes,
        "labels": labels,
        "sign_ids": sign_ids,
        "scaler_mean": [round(float(v), 6) for v in scaler_mean],
        "scaler_scale": [round(float(v), 6) for v in scaler_scale],
        "val_accuracy": round(ort_acc, 4),
    }
    with open(META_PATH, "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=2)
    print(f"Saved metadata to: {META_PATH}")


if __name__ == "__main__":
    main()
