
import sqlite3
import time
import re

# connect to database
conn = sqlite3.connect("scam_calls.db", check_same_thread=False)
cursor = conn.cursor()

# create table if it does not exist
cursor.execute("""
CREATE TABLE IF NOT EXISTS scam_calls(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    transcript TEXT,
    risk_score REAL,
    stages TEXT,
    timestamp TEXT
)
""")

conn.commit()


# remove sensitive information
def sanitize_transcript(text):

    # remove OTP codes
    text = re.sub(r"\b\d{4,6}\b", "[OTP]", text)

    # remove phone numbers
    text = re.sub(r"\b\d{10}\b", "[PHONE]", text)

    return text


# save only scam calls
def save_call(transcript, risk_score, stages):

    # only store calls that look like scams
    if risk_score < 0.6:
        return

    safe_text = sanitize_transcript(transcript)

    cursor.execute("""
    INSERT INTO scam_calls (transcript, risk_score, stages, timestamp)
    VALUES (?, ?, ?, ?)
    """, (safe_text, risk_score, str(stages), time.ctime()))

    conn.commit()

