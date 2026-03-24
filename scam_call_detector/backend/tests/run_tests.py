import sys
import os
import time

# --------------------------------------------------
# Fix Python import path so backend modules work
# --------------------------------------------------

current_dir = os.path.dirname(__file__)
backend_dir = os.path.abspath(os.path.join(current_dir, ".."))

if backend_dir not in sys.path:
    sys.path.insert(0, backend_dir)

# --------------------------------------------------
# Import Scam Detector
# --------------------------------------------------

from detector import ScamDetector

detector = ScamDetector()

# --------------------------------------------------
# Dataset path
# --------------------------------------------------

dataset_path = os.path.join(current_dir, "dataset.txt")

# --------------------------------------------------
# Metrics
# --------------------------------------------------

correct = 0
total = 0

true_positive = 0
true_negative = 0
false_positive = 0
false_negative = 0

total_time = 0


print("\nRunning Scam Detection Tests\n")
print("-------------------------------------")

# --------------------------------------------------
# Process dataset
# --------------------------------------------------

with open(dataset_path, encoding="utf-8") as f:

    for line in f:

        line = line.strip()

        if not line:
            continue

        # skip header row if present
        if line.lower().startswith("call_id"):
            continue

        call_id, true_type, transcript = [x.strip() for x in line.split("|", 2)] 

        start = time.time()

        result = detector.process_text(transcript)

        end = time.time()

        processing_time = end - start
        total_time += processing_time

        risk_score = result[0]

        # --------------------------------------------------
        # UPDATED THRESHOLD
        # --------------------------------------------------
        if risk_score > 0.25:
            predicted = "scam"
        else:
            predicted = "normal"

        # accuracy check
        if predicted == true_type:
            correct += 1

        # confusion matrix
        if true_type == "scam" and predicted == "scam":
            true_positive += 1

        elif true_type == "normal" and predicted == "normal":
            true_negative += 1

        elif true_type == "normal" and predicted == "scam":
            false_positive += 1

        elif true_type == "scam" and predicted == "normal":
            false_negative += 1

        total += 1

        print(
            f"Call {call_id} | True: {true_type} | Predicted: {predicted} | Risk: {round(risk_score,3)}"
        )

# --------------------------------------------------
# Final Results
# --------------------------------------------------

accuracy = correct / total if total > 0 else 0
avg_time = total_time / total if total > 0 else 0

print("\n-------------------------------------")
print("Evaluation Results")
print("-------------------------------------")

print("Total Calls Tested:", total)
print("Correct Predictions:", correct)

print("\nConfusion Matrix")
print("True Positive :", true_positive)
print("True Negative :", true_negative)
print("False Positive:", false_positive)
print("False Negative:", false_negative)

print("\nAccuracy:", round(accuracy, 3))
print("Average Processing Time:", round(avg_time, 4), "seconds")