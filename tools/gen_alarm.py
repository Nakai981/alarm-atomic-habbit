"""Generate a 2-second 44.1kHz mono 16-bit WAV alarm sound."""

import math
import os
import struct
import wave


def main() -> None:
    out_dir = os.path.join("assets", "sounds")
    os.makedirs(out_dir, exist_ok=True)
    out_path = os.path.join(out_dir, "alarm.wav")

    sample_rate = 44100
    duration_sec = 2.0
    total_samples = int(sample_rate * duration_sec)
    amplitude = 18000

    # 4 cycles of 0.5s: 0.15s 880Hz, 0.05s silence, 0.15s 1320Hz, 0.15s silence
    with wave.open(out_path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)

        frames = bytearray()
        for i in range(total_samples):
            t = i / sample_rate
            phase = t % 0.5
            if phase < 0.15:
                freq = 880.0
                env = min(1.0, phase / 0.01, (0.15 - phase) / 0.01)
                val = int(amplitude * env * math.sin(2.0 * math.pi * freq * t))
            elif 0.20 <= phase < 0.35:
                freq = 1320.0
                local = phase - 0.20
                env = min(1.0, local / 0.01, (0.15 - local) / 0.01)
                val = int(amplitude * env * math.sin(2.0 * math.pi * freq * t))
            else:
                val = 0
            frames.extend(struct.pack("<h", val))

        wf.writeframes(bytes(frames))


if __name__ == "__main__":
    main()
