"""
نماذج ومساعدات مشتركة بين train_model.py و live_predict.py.
"""

from __future__ import annotations

import numpy as np
import torch
import torch.nn as nn


class BiLSTMSignClassifier(nn.Module):
    """نموذج BiLSTM خفيف وسريع للتشغيل الأوفلاين على تسلسلات (B, T, F)."""

    def __init__(
        self,
        input_dim: int = 225,
        num_classes: int = 10,
        hidden_dim: int = 64,
        num_layers: int = 2,
        dropout: float = 0.3,
    ) -> None:
        super().__init__()
        self.proj = nn.Sequential(
            nn.Linear(input_dim, hidden_dim),
            nn.LayerNorm(hidden_dim),
            nn.ReLU(),
            nn.Dropout(dropout),
        )
        self.lstm = nn.LSTM(
            input_size=hidden_dim,
            hidden_size=hidden_dim,
            num_layers=num_layers,
            batch_first=True,
            bidirectional=True,
            dropout=dropout if num_layers > 1 else 0.0,
        )
        self.head = nn.Sequential(
            nn.Linear(hidden_dim * 4, hidden_dim),
            nn.ReLU(),
            nn.Dropout(dropout),
            nn.Linear(hidden_dim, num_classes),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        # x: (B, T, F)
        h = self.proj(x)
        out, _ = self.lstm(h)  # (B, T, 2*H)
        mean_pool = out.mean(dim=1)
        max_pool = out.max(dim=1).values
        pooled = torch.cat([mean_pool, max_pool], dim=1)  # (B, 4*H)
        return self.head(pooled)


class CNN1DSignClassifier(nn.Module):
    """نموذج 1D-CNN خفيف للتشغيل الأوفلاين على تسلسلات (B, T, F)."""

    def __init__(
        self,
        input_dim: int = 225,
        num_classes: int = 10,
        channels: int = 128,
        dropout: float = 0.3,
    ) -> None:
        super().__init__()
        self.net = nn.Sequential(
            nn.Conv1d(input_dim, channels, kernel_size=5, padding=2),
            nn.BatchNorm1d(channels),
            nn.ReLU(),
            nn.Dropout(dropout),
            nn.Conv1d(channels, channels, kernel_size=3, padding=1),
            nn.BatchNorm1d(channels),
            nn.ReLU(),
            nn.Dropout(dropout),
        )
        self.head = nn.Linear(channels * 2, num_classes)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        # x: (B, T, F) -> (B, F, T)
        h = self.net(x.transpose(1, 2))
        mean_pool = h.mean(dim=2)
        max_pool = h.max(dim=2).values
        return self.head(torch.cat([mean_pool, max_pool], dim=1))


def extract_temporal_stats(X: np.ndarray) -> np.ndarray:
    """
    يحول مصفوفة تسلسلية (N, T, F) إلى ميزات زمنية وإحصائية (N, 6*F)
    لاستخدامها مع مصنفات scikit-learn السريعة.
    """
    if X.ndim == 2:
        X = X[np.newaxis, ...]

    t = X.shape[1]
    mid = max(1, t // 2)
    mean_all = X.mean(axis=1)
    std_all = X.std(axis=1)
    min_all = X.min(axis=1)
    max_all = X.max(axis=1)
    first_half = X[:, :mid, :].mean(axis=1)
    second_half = X[:, mid:, :].mean(axis=1) if t > 1 else first_half
    vel = np.diff(X, axis=1).mean(axis=1) if t > 1 else np.zeros_like(mean_all)
    return np.concatenate([mean_all, std_all, min_all, max_all, second_half - first_half, vel], axis=1).astype(
        np.float32
    )


def standardize_sequences(
    X: np.ndarray,
    mean: np.ndarray,
    std: np.ndarray,
) -> np.ndarray:
    """يطبق التقييس القياسي على مصفوفة (N, T, F) أو (T, F)."""
    safe_std = np.where(std < 1e-6, 1.0, std)
    return ((X - mean) / safe_std).astype(np.float32)
