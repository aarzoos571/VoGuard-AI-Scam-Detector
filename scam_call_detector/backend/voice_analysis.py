import librosa
import numpy as np

def preprocess_audio(file):

    y, sr = librosa.load(file, sr=16000)
    y = librosa.util.normalize(y)

    return y, sr


def extract_voice_features(file):

    y, sr = preprocess_audio(file)

    if np.max(np.abs(y)) < 1e-5:
        return {
            "pitch_variance": 0,
            "speech_rate": 0,
            "energy": 0,
            "stress_score": 0
        }

    pitch = librosa.yin(y, fmin=50, fmax=300)
    pitch = np.nan_to_num(pitch)

    pitch_variance = float(np.var(pitch))
    speech_rate = float(len(y) / sr)
    energy = float(np.mean(y ** 2))

    stress_score = min((pitch_variance * 0.01) + (energy * 10), 1.0)

    return {
        "pitch_variance": pitch_variance,
        "speech_rate": speech_rate,
        "energy": energy,
        "stress_score": stress_score
    }