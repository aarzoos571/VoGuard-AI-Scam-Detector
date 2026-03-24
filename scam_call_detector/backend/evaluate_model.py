import csv
from detector import ScamDetector

correct = 0
total = 0

with open("voguard_phone_call_dataset.csv", encoding="utf-8") as f:

    reader = csv.DictReader(f)

    for row in reader:

        detector = ScamDetector()

        transcript = row["Transcript_Text"]
        label = row["Label"]

        lines = transcript.split("\n")

        risk = 0

        for line in lines:
            r, *_ = detector.process_text(line)
            risk = max(risk, r)

        prediction = "SCAM" if risk > 0.25 else "NORMAL"

        if prediction == label:
            correct += 1

        total += 1


accuracy = correct / total

print("Total:", total)
print("Correct:", correct)
print("Accuracy:", accuracy)