import random
import csv

TOTAL_TRANSCRIPTS = 500
SCAM_COUNT = 250
NORMAL_COUNT = 250

# -----------------------------
# Phrase pools
# -----------------------------

greetings = [
    "Hello", "Good afternoon", "Hi there", "Greetings", "Hello sir", "Hello ma'am"
]

# Stronger urgency phrases (for scam detection)
urgency_phrases = [
    "Your bank account will be blocked today",
    "Your account will be frozen due to suspicious activity",
    "Immediate action required or your account will be blocked",
    "Your bank account is at risk of being suspended",
    "Your account security verification is urgent"
]

# Stronger verification phrases
sensitive_requests = [
    "We need to verify your bank account details",
    "Please confirm your bank verification information",
    "We need to validate your bank account identity",
    "Please confirm your account verification details",
    "Your bank account requires verification"
]

# Stronger OTP requests
otp_requests = [
    "I will send you an OTP please read the OTP to me",
    "You will receive a verification code please share the OTP",
    "Please tell me the OTP sent to your phone for verification",
    "Confirm the OTP so your account is not blocked"
]

# -----------------------------
# Scam scenarios
# -----------------------------

scam_roles = [
    "bank security department",
    "KYC verification department",
    "parcel delivery service",
    "technical support team",
    "lottery department",
    "insurance department",
    "payment security division",
    "refund processing team"
]

scam_openers = [
    "I am calling regarding your bank account verification",
    "This call is about an urgent bank verification",
    "We are reviewing your account security",
    "Your bank account requires urgent verification"
]

victim_responses = [
    "Okay, what is the issue?",
    "I wasn't aware of that.",
    "That sounds serious.",
    "What do I need to do?"
]

victim_questions = [
    "Is this really necessary?",
    "Why is my account at risk?",
    "How long will this take?",
    "What information do you need?"
]

# -----------------------------
# Normal call scenarios
# -----------------------------

normal_openers = [
    "Hey, how are you?",
    "Hi, just calling to check in.",
    "Hello, are you free to talk?"
]

friend_topics = [
    "Want to grab dinner later?",
    "Did you finish that movie we talked about?",
    "Are we still meeting this weekend?"
]

family_topics = [
    "Did you reach home safely?",
    "Don't forget the groceries.",
    "How was your day at work?"
]

work_topics = [
    "Did you review the project file?",
    "We have a meeting tomorrow morning.",
    "Can you send me the report?"
]

delivery_topics = [
    "Your package will arrive today.",
    "I'm outside your address with the delivery.",
    "Please confirm your location."
]

restaurant_topics = [
    "I'd like to reserve a table for tonight.",
    "Do you have availability for four people?"
]

appointment_topics = [
    "I'd like to schedule an appointment.",
    "Can we move the meeting to tomorrow?"
]

normal_replies = [
    "Sure, that works.",
    "Okay, sounds good.",
    "Let me check.",
    "Yes, that's fine."
]

# -----------------------------
# Helper functions
# -----------------------------

def generate_scam_transcript():
    lines = []
    role = random.choice(scam_roles)

    lines.append(f"Scammer: {random.choice(greetings)}, I am calling from the {role}.")
    lines.append(f"Victim: {random.choice(victim_responses)}")

    lines.append(f"Scammer: {random.choice(scam_openers)}.")
    lines.append(f"Scammer: {random.choice(urgency_phrases)}.")

    lines.append(f"Victim: {random.choice(victim_questions)}")

    lines.append(f"Scammer: {random.choice(sensitive_requests)}.")
    lines.append("Victim: Okay, go ahead.")

    lines.append(f"Scammer: {random.choice(otp_requests)}.")
    lines.append("Victim: I just received a message on my phone.")
    lines.append("Scammer: Please read the OTP so I can complete the verification.")

    return "\n".join(lines)


def generate_normal_transcript():
    lines = []

    topic_group = random.choice([
        friend_topics,
        family_topics,
        work_topics,
        delivery_topics,
        restaurant_topics,
        appointment_topics
    ])

    lines.append(f"Caller: {random.choice(normal_openers)}")
    lines.append("Receiver: Hi, what's up?")

    lines.append(f"Caller: {random.choice(topic_group)}")
    lines.append(f"Receiver: {random.choice(normal_replies)}")

    lines.append("Caller: I just wanted to confirm the plan.")
    lines.append("Receiver: That's fine with me.")
    lines.append("Caller: Great, I'll handle the rest.")
    lines.append("Receiver: Thanks for letting me know.")

    return "\n".join(lines)

# -----------------------------
# Dataset generation
# -----------------------------

dataset = []
transcript_id = 1

for _ in range(SCAM_COUNT):
    dataset.append({
        "Transcript_ID": f"{transcript_id:03}",
        "Label": "SCAM",
        "Transcript_Text": generate_scam_transcript()
    })
    transcript_id += 1

for _ in range(NORMAL_COUNT):
    dataset.append({
        "Transcript_ID": f"{transcript_id:03}",
        "Label": "NORMAL",
        "Transcript_Text": generate_normal_transcript()
    })
    transcript_id += 1

random.shuffle(dataset)

# -----------------------------
# Save CSV
# -----------------------------

with open("voguard_phone_call_dataset.csv", "w", newline="", encoding="utf-8") as f:
    writer = csv.DictWriter(
        f,
        fieldnames=["Transcript_ID", "Label", "Transcript_Text"]
    )
    writer.writeheader()
    writer.writerows(dataset)

print("Dataset generated: voguard_phone_call_dataset.csv")
print("Total transcripts:", len(dataset))